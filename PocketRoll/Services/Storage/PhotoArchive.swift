import Foundation
import SwiftData
import ImageIO
import UniformTypeIdentifiers

actor PhotoArchive: ModelActor, OriginalPhotoStoring, PhotoExportPreparing {
    nonisolated let modelContainer: ModelContainer
    nonisolated let modelExecutor: any ModelExecutor
    private let files: PhotoFiles
    private let exports: ExportFiles
    private let renderer: any FilmDerivativeRendering
    private var renderingExports: Set<UUID> = []

    init(root: URL, allowsSave: Bool = true, exportRoot: URL? = nil, renderer: any FilmDerivativeRendering = FilmEngine.shared) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        files = PhotoFiles(root: root)
        exports = ExportFiles(root: exportRoot ?? root.appending(path: ".Exports"))
        self.renderer = renderer
        let schema = Schema([PhotoRecord.self, RollRecord.self])
        let configuration = ModelConfiguration(schema: schema, url: root.appending(path: "Rolls.store"), allowsSave: allowsSave, cloudKitDatabase: .none)
        modelContainer = try ModelContainer(for: schema, configurations: [configuration])
        let context = ModelContext(modelContainer)
        context.autosaveEnabled = false
        modelExecutor = DefaultSerialModelExecutor(modelContext: context)
    }

    func removeExpiredExports() throws { try exports.removeExpired() }

    func prepareExport(for id: UUID) async throws -> PreparedExport {
        guard !renderingExports.contains(id) else { throw PhotoExportError.preparing }
        guard let record = try record(id) else { throw PhotoLibraryError.missingPhoto }
        let capture = CapturedPhoto(id: id, createdAt: record.createdAt, originalURL: files.original(id))
        let stock = FilmStock(rawValue: record.filmRawValue) ?? .p400
        renderingExports.insert(id)
        defer { renderingExports.remove(id) }
        // Hold a deletion lease across the actor hop; derivatives live inside the capture folder.
        let derivative = try await renderer.derivative(capture, stock: stock)
        try Task.checkCancellation()
        return try exports.copy(derivative, stock: stock)
    }

    func discardExport(_ id: UUID) throws { try exports.discard(id) }

    func save(_ capture: PendingCapture) throws -> CapturedPhoto {
        let photo = try files.save(capture)
        // Retrying a durable file after a metadata failure is safe and never consumes another slot.
        guard try record(capture.id) == nil else { return photo }
        do {
            try insert(CaptureJournal(id: capture.id, createdAt: capture.createdAt, film: capture.film))
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw error
        }
        return photo
    }

    func snapshot() throws -> LibrarySnapshot {
        var notices: [String] = []
        // A staged directory with metadata means deletion was not committed: restore it.
        // Without metadata it represents a committed, user-approved deletion: finish cleanup.
        for id in try files.captureIDs(in: files.trash) {
            do {
                if try record(id) != nil { try files.restore(id) }
                else { try files.purge(id) }
            } catch { notices.append("Some interrupted file operations need another retry.") }
        }
        let knownIDs = Set(try modelContext.fetch(FetchDescriptor<PhotoRecord>()).map(\.id))
        var recovered: [CaptureJournal] = []
        for id in try files.captureIDs(in: files.root) where !knownIDs.contains(id) {
            do {
                if let journal = try files.recoveredJournal(id) { recovered.append(journal) }
            } catch { notices.append("An original is preserved but its capture information could not be read.") }
        }
        do {
            for journal in recovered.sorted(by: {
                $0.createdAt == $1.createdAt ? $0.id.uuidString < $1.id.uuidString : $0.createdAt < $1.createdAt
            }) { try insert(journal) }
            if modelContext.hasChanges { try modelContext.save() }
        } catch {
            modelContext.rollback()
            throw error
        }
        let records = try modelContext.fetch(FetchDescriptor<PhotoRecord>(sortBy: [SortDescriptor(\.roll, order: .reverse), SortDescriptor(\.exposure, order: .reverse)]))
        let photos = records.map { item in
            LibraryPhoto(capture: CapturedPhoto(id: item.id, createdAt: item.createdAt, originalURL: files.original(item.id)),
                         roll: item.roll, exposure: item.exposure, film: FilmStock(rawValue: item.filmRawValue) ?? .p400,
                         isFavorite: item.isFavorite, isMissing: !FileManager.default.fileExists(atPath: files.original(item.id).path))
        }
        return LibrarySnapshot(photos: photos, recoveryNotice: notices.isEmpty ? nil : Set(notices).sorted().joined(separator: " "))
    }

    func setFilm(_ film: FilmStock, for id: UUID) throws {
        guard let photo = try record(id) else { throw PhotoLibraryError.missingPhoto }
        photo.filmRawValue = film.rawValue
        try commitMetadata()
    }

    func thumbnail(for id: UUID, stock: FilmStock) async throws -> CGImage {
        guard let photo = try record(id) else { throw PhotoLibraryError.missingPhoto }
        let folder = files.directory(id).appending(path: "thumbnails", directoryHint: .isDirectory)
        let destination = folder.appending(path: "\(stock.rawValue)-v\(FilmEngine.recipeVersion).jpg")
        if FileManager.default.fileExists(atPath: destination.path),
           let source = CGImageSourceCreateWithURL(destination as CFURL, nil),
           let image = CGImageSourceCreateImageAtIndex(source, 0, nil) { return image }
        let capture = CapturedPhoto(id: id, createdAt: photo.createdAt, originalURL: files.original(id))
        let image = try await FilmEngine.shared.preview(capture, stock: stock, maximumDimension: 360)
        try Task.checkCancellation()
        // Rendering yields. Deletion may have completed meanwhile; never recreate a removed folder.
        guard try record(id) != nil, FileManager.default.fileExists(atPath: capture.originalURL.path) else {
            throw PhotoLibraryError.missingPhoto
        }
        let data = NSMutableData()
        guard let output = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw FilmProcessingError.renderFailed
        }
        CGImageDestinationAddImage(output, image, [kCGImageDestinationLossyCompressionQuality: 0.85] as CFDictionary)
        guard CGImageDestinationFinalize(output) else { throw FilmProcessingError.renderFailed }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try (data as Data).write(to: destination, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return image
    }

    func setFavorite(_ favorite: Bool, for id: UUID) throws {
        guard let photo = try record(id) else { throw PhotoLibraryError.missingPhoto }
        photo.isFavorite = favorite
        try commitMetadata()
    }

    func delete(_ id: UUID) throws {
        guard !renderingExports.contains(id) else { throw PhotoExportError.preparing }
        guard let photo = try record(id) else { throw PhotoLibraryError.missingPhoto }
        let staged = try files.stageDeletion(id)
        modelContext.delete(photo)
        do { try modelContext.save() }
        catch {
            modelContext.rollback()
            if staged {
                do { try files.restore(id) }
                catch { throw PhotoLibraryError.deleteRecovery }
            }
            throw error
        }
        if staged {
            do { try files.purge(id) }
            catch { throw PhotoLibraryError.cleanupPending }
        }
    }

    private func commitMetadata() throws {
        do { try modelContext.save() }
        catch { modelContext.rollback(); throw error }
    }

    private func record(_ id: UUID) throws -> PhotoRecord? {
        var request = FetchDescriptor<PhotoRecord>(predicate: #Predicate { $0.id == id })
        request.fetchLimit = 1
        return try modelContext.fetch(request).first
    }

    private func insert(_ journal: CaptureJournal) throws {
        var request = FetchDescriptor<RollRecord>(sortBy: [SortDescriptor(\.number, order: .reverse)])
        request.fetchLimit = 1
        let last = try modelContext.fetch(request).first
        let roll: RollRecord
        if let last, last.nextExposure <= 24 { roll = last }
        else {
            roll = RollRecord(number: (last?.number ?? 0) + 1)
            modelContext.insert(roll)
        }
        modelContext.insert(PhotoRecord(journal: journal, roll: roll.number, exposure: roll.nextExposure))
        roll.nextExposure += 1
    }
}

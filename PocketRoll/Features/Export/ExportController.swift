import Foundation
import Observation

@MainActor
@Observable
final class ExportController {
    private(set) var isBusy = false
    private(set) var message: String?
    private(set) var canOpenSettings = false
    var share: PreparedExport?
    var isOccupied: Bool { isBusy || share != nil }

    @ObservationIgnored private let exports: any PhotoExportPreparing
    @ObservationIgnored private let photos: any PhotosSaving
    @ObservationIgnored private var operationID = UUID()
    @ObservationIgnored private var shareOperations: [UUID: UUID] = [:]

    init(exports: any PhotoExportPreparing, photos: any PhotosSaving = PhotosService()) {
        self.exports = exports
        self.photos = photos
    }

    func save(_ id: UUID) async {
        guard !isOccupied else { return }
        begin()
        defer { isBusy = false }
        var prepared: PreparedExport?
        do {
            var permission = await photos.authorization()
            if permission == .notDetermined { permission = await photos.requestAuthorization() }
            try Task.checkCancellation()
            guard permission == .authorized else {
                canOpenSettings = permission == .denied
                message = permission == .denied
                    ? "Photos access is off. Allow adding photos in Settings, or share this print. Your original is safe in Rolls."
                    : "Device restrictions prevent saving to Photos. Your original is safe in Rolls."
                return
            }
            let file = try await exports.prepareExport(for: id)
            prepared = file
            try Task.checkCancellation()
            try await photos.save(file.url)
            message = "\(file.stock.rawValue.uppercased()) saved to Photos."
        } catch is CancellationError { message = "Export cancelled. Your original is safe in Rolls." }
        catch { message = "Could not save to Photos. Your original is safe in Rolls. \(error.localizedDescription)" }
        if let prepared { await discard(prepared) }
    }

    func prepareShare(_ id: UUID) async {
        guard !isOccupied else { return }
        begin()
        defer { isBusy = false }
        do {
            let file = try await exports.prepareExport(for: id)
            if Task.isCancelled {
                await discard(file)
                return
            }
            shareOperations[file.id] = operationID
            share = file
        } catch is CancellationError { message = "Export cancelled. Your original is safe in Rolls." }
        catch { message = "Could not prepare this print. Your original is safe in Rolls. \(error.localizedDescription)" }
    }

    func finishedSharing(_ file: PreparedExport, errorMessage: String?) async {
        guard let operation = shareOperations.removeValue(forKey: file.id) else { return }
        if share?.id == file.id { share = nil }
        do { try await exports.discardExport(file.id) }
        catch {
            if operationID == operation { message = "The temporary sharing copy will be cleaned up later." }
        }
        if operationID == operation, let errorMessage {
            message = "Sharing could not finish. \(errorMessage) Your original is safe in Rolls."
        }
    }

    private func begin() {
        operationID = UUID()
        isBusy = true
        message = nil
        canOpenSettings = false
    }

    private func discard(_ file: PreparedExport) async {
        do { try await exports.discardExport(file.id) }
        catch { message = (message ?? "") + " The temporary copy will be cleaned up later." }
    }
}

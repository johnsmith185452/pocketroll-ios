import Foundation

struct CaptureJournal: Codable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    let film: FilmStock
}

enum PhotoLibraryError: LocalizedError {
    case conflictingOriginal, missingPhoto, deleteRecovery, cleanupPending

    var errorDescription: String? {
        switch self {
        case .conflictingOriginal: "An existing original has different capture information. It has been preserved."
        case .missingPhoto: "This photo is no longer in Rolls."
        case .deleteRecovery: "The delete could not finish. Reopen Rolls to recover the saved photo."
        case .cleanupPending: "The photo was removed from Rolls. File cleanup will retry when Rolls opens."
        }
    }
}

// Synchronous file operations run only inside the owning storage actor. No transaction yields.
struct PhotoFiles: Sendable {
    let root: URL
    private var manager: FileManager { .default }
    var trash: URL { root.appending(path: ".Trash", directoryHint: .isDirectory) }

    func directory(_ id: UUID) -> URL { root.appending(path: id.uuidString, directoryHint: .isDirectory) }
    func original(_ id: UUID) -> URL { directory(id).appending(path: "original.jpg") }

    func save(_ capture: PendingCapture) throws -> CapturedPhoto {
        guard !capture.data.isEmpty else { throw CameraServiceError.emptyCapture }
        let folder = directory(capture.id)
        let destination = original(capture.id)
        let journalURL = folder.appending(path: "capture.json")
        let journal = CaptureJournal(id: capture.id, createdAt: capture.createdAt, film: capture.film)
        if manager.fileExists(atPath: journalURL.path) {
            let existing = try JSONDecoder().decode(CaptureJournal.self, from: Data(contentsOf: journalURL))
            guard existing == journal else { throw PhotoLibraryError.conflictingOriginal }
        }
        if manager.fileExists(atPath: destination.path) {
            guard try Data(contentsOf: destination) == capture.data else { throw PhotoLibraryError.conflictingOriginal }
        } else {
            try manager.createDirectory(at: folder, withIntermediateDirectories: true)
            // Journal first: a crash after the original rename can always be indexed at next launch.
            try JSONEncoder().encode(journal).write(to: journalURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            let temporary = folder.appending(path: UUID().uuidString + ".partial")
            do {
                try capture.data.write(to: temporary, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
                try manager.moveItem(at: temporary, to: destination)
            } catch {
                try? manager.removeItem(at: temporary)
                throw error
            }
        }
        return CapturedPhoto(id: capture.id, createdAt: capture.createdAt, originalURL: destination)
    }

    func captureIDs(in folder: URL) throws -> [UUID] {
        guard manager.fileExists(atPath: folder.path) else { return [] }
        return try manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            .compactMap { url in
                let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
                guard values.isDirectory == true, values.isSymbolicLink != true else { return nil }
                return UUID(uuidString: url.lastPathComponent)
            }
    }

    func recoveredJournal(_ id: UUID) throws -> CaptureJournal? {
        let source = original(id)
        guard manager.fileExists(atPath: source.path) else { return nil }
        let journalURL = directory(id).appending(path: "capture.json")
        if manager.fileExists(atPath: journalURL.path) {
            let journal = try JSONDecoder().decode(CaptureJournal.self, from: Data(contentsOf: journalURL))
            guard journal.id == id else { throw PhotoLibraryError.conflictingOriginal }
            return journal
        }
        // Earlier builds have immutable originals without a journal. Read only app-owned metadata.
        let date = try source.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()
        return CaptureJournal(id: id, createdAt: date, film: .p400)
    }

    func stageDeletion(_ id: UUID) throws -> Bool {
        guard manager.fileExists(atPath: directory(id).path) else { return false }
        try manager.createDirectory(at: trash, withIntermediateDirectories: true)
        try manager.moveItem(at: directory(id), to: trash.appending(path: id.uuidString))
        return true
    }

    func restore(_ id: UUID) throws {
        try manager.moveItem(at: trash.appending(path: id.uuidString), to: directory(id))
    }

    func purge(_ id: UUID) throws {
        try manager.removeItem(at: trash.appending(path: id.uuidString))
    }
}

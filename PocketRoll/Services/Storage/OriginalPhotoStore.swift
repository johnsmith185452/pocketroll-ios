import Foundation

protocol OriginalPhotoStoring: Sendable {
    func save(_ capture: PendingCapture) async throws -> CapturedPhoto
}

actor OriginalPhotoStore: OriginalPhotoStoring {
    private let root: URL

    init(root: URL = URL.applicationSupportDirectory.appending(path: "Captures", directoryHint: .isDirectory)) {
        self.root = root
    }

    func save(_ capture: PendingCapture) throws -> CapturedPhoto {
        guard !capture.data.isEmpty else { throw CameraServiceError.emptyCapture }
        let manager = FileManager.default
        let directory = root.appending(path: capture.id.uuidString, directoryHint: .isDirectory)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let original = directory.appending(path: "original.jpg")
        let temporary = directory.appending(path: UUID().uuidString + ".partial")
        do {
            try capture.data.write(to: temporary, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            // Same-volume rename exposes only a complete file and refuses an existing original.
            try manager.moveItem(at: temporary, to: original)
        } catch {
            try? manager.removeItem(at: temporary)
            throw error
        }
        return CapturedPhoto(id: capture.id, createdAt: capture.createdAt, originalURL: original)
    }
}

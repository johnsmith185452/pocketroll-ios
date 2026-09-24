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
        try PhotoFiles(root: root).save(capture)
    }
}

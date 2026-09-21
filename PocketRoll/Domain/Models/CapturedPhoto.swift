import Foundation

struct CaptureRequest: Equatable, Sendable {
    let id = UUID()
    let createdAt = Date()
}

struct CapturedPhoto: Identifiable, Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    let originalURL: URL
}

struct PendingCapture: Equatable, Sendable {
    let id: UUID
    let createdAt: Date
    let data: Data

    init(data: Data, id: UUID = UUID(), createdAt: Date = Date()) {
        self.id = id
        self.createdAt = createdAt
        self.data = data
    }
}

enum FlashSetting: String, CaseIterable, Sendable {
    case off, auto, on
}

enum CameraAuthorization: Equatable, Sendable {
    case notDetermined, authorized, denied, restricted
}

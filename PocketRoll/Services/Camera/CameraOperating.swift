import Foundation

struct CameraConnection: Sendable {
    let previewSource: CameraPreviewSource?
    let maximumZoom: Double
    let flashModes: [FlashSetting]
}

enum CameraEvent: Sendable {
    case shutter(UUID)
    case interrupted
    case recovered
    case failed(String)
}

// The controller tests substitute hardware; the production implementation is AVFoundation.
protocol CameraOperating: Sendable {
    var events: AsyncStream<CameraEvent> { get }
    func authorization() async -> CameraAuthorization
    func requestAuthorization() async -> Bool
    func start() async throws -> CameraConnection
    func stop() async
    func capture(request: CaptureRequest, flash: FlashSetting, rotation: Double) async throws -> Data
    func zoom(to factor: Double) async throws -> Double
    func focus(x: Double, y: Double) async throws
}

enum CameraServiceError: LocalizedError {
    case noCamera, permission, configuration, notReady, emptyCapture, busy, unsupportedFlash

    var errorDescription: String? {
        switch self {
        case .noCamera: "A camera is not available on this device. Use an iPhone to take photos."
        case .permission: "Camera access is required to take a photo."
        case .configuration: "The camera could not be configured. Try opening it again."
        case .notReady: "The camera is not ready yet."
        case .emptyCapture: "The camera did not return a photo. Please try again."
        case .busy: "A photo is already being captured."
        case .unsupportedFlash: "This flash setting is not available."
        }
    }
}

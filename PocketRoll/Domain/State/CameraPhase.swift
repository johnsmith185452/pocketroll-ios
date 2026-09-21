import Foundation

enum CameraPhase: Equatable {
    case booting
    case permissionRequired(CameraAuthorization)
    case ready
    case focusing
    case capturing(CaptureRequest)
    case processing(PendingCapture)
    case ejecting(CapturedPhoto)
    case developing(CapturedPhoto)
    case revealed(CapturedPhoto)
    case suspended
    case interrupted
    case error(String)
    case saveFailed(PendingCapture, String)

    var allowsCapture: Bool { self == .ready }

    var isCapturing: Bool {
        if case .capturing = self { return true }
        return false
    }

    var activeCaptureID: UUID? {
        switch self {
        case .capturing(let request): request.id
        case .processing(let capture): capture.id
        default: nil
        }
    }

    var ownsPhoto: Bool {
        switch self {
        case .capturing, .processing, .ejecting, .developing, .revealed, .saveFailed: true
        default: false
        }
    }

    var statusLabel: String {
        switch self {
        case .booting: "STARTING"
        case .permissionRequired: "CAMERA ACCESS"
        case .ready: "READY"
        case .focusing: "FOCUS"
        case .capturing: "EXPOSING"
        case .processing: "KEEPING ORIGINAL"
        case .ejecting: "EJECTING"
        case .developing: "DEVELOPING"
        case .revealed: "ORIGINAL SAFE"
        case .suspended: "PAUSED"
        case .interrupted: "INTERRUPTED"
        case .error: "CAMERA UNAVAILABLE"
        case .saveFailed: "SAVE NEEDS ATTENTION"
        }
    }
}

import Foundation

enum CameraPhase: Equatable {
    case booting
    case permissionRequired(CameraAuthorization)
    case ready
    case focusing
    case capturing
    case processing(PendingCapture)
    case revealed(CapturedPhoto)
    case suspended
    case interrupted
    case error(String)
    case saveFailed(PendingCapture, String)

    var allowsCapture: Bool { self == .ready }

    var ownsPhoto: Bool {
        switch self {
        case .capturing, .processing, .revealed, .saveFailed: true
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
        case .revealed: "ORIGINAL SAFE"
        case .suspended: "PAUSED"
        case .interrupted: "INTERRUPTED"
        case .error: "CAMERA UNAVAILABLE"
        case .saveFailed: "SAVE NEEDS ATTENTION"
        }
    }
}

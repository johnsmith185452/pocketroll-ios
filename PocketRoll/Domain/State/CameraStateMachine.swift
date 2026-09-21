import Foundation

struct CameraStateMachine {
    private(set) var phase: CameraPhase = .booting

    @discardableResult
    mutating func transition(to next: CameraPhase) -> Bool {
        guard permits(next) else { return false }
        phase = next
        return true
    }

    private func permits(_ next: CameraPhase) -> Bool {
        switch (phase, next) {
        case (.booting, .booting), (.booting, .ready), (.booting, .permissionRequired),
             (.booting, .interrupted), (.booting, .error), (.booting, .suspended),
             (.permissionRequired, .booting), (.permissionRequired, .suspended),
             (.ready, .booting), (.ready, .focusing), (.ready, .capturing),
             (.ready, .interrupted), (.ready, .error), (.ready, .suspended),
             (.focusing, .ready), (.focusing, .booting), (.focusing, .interrupted),
             (.focusing, .error), (.focusing, .suspended),
             (.capturing, .error), (.capturing, .suspended),
             (.revealed, .suspended),
             (.interrupted, .ready), (.interrupted, .booting), (.interrupted, .error),
             (.interrupted, .interrupted), (.interrupted, .suspended),
             (.suspended, .booting), (.suspended, .suspended),
             (.error, .booting), (.error, .ready), (.error, .error),
             (.error, .interrupted), (.error, .suspended):
            return true
        case let (.capturing(request), .processing(capture)):
            return capture.id == request.id && capture.createdAt == request.createdAt && !capture.data.isEmpty
        case let (.processing(capture), .ejecting(photo)):
            return capture.id == photo.id && capture.createdAt == photo.createdAt && photo.originalURL.isFileURL
        case let (.ejecting(current), .developing(photo)),
             let (.developing(current), .revealed(photo)):
            return current == photo
        case let (.processing(current), .saveFailed(pending, _)),
             let (.saveFailed(current, _), .processing(pending)):
            return current == pending
        default:
            return false
        }
    }
}

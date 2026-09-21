import AVFoundation

// Immutable bridge to the main-actor preview layer. Session configuration and device
// mutations remain owned by AVCameraService; only preview attachment crosses that boundary.
final class CameraPreviewSource: @unchecked Sendable {
    private let session: AVCaptureSession
    let device: AVCaptureDevice

    init(session: AVCaptureSession, device: AVCaptureDevice) {
        self.session = session
        self.device = device
    }

    @MainActor
    func connect(to layer: AVCaptureVideoPreviewLayer) {
        layer.session = session
    }
}

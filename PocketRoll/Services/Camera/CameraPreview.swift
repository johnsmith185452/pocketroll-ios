import AVFoundation
import SwiftUI
import UIKit

struct CameraPreview: UIViewRepresentable {
    let source: CameraPreviewSource
    let focus: @MainActor (CGPoint) -> Void
    let rotationChanged: @MainActor (Double) -> Void

    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.focus = focus
        view.rotationChanged = rotationChanged
        view.connect(source: source)
        return view
    }

    func updateUIView(_ view: CameraPreviewView, context: Context) {
        view.focus = focus
        view.rotationChanged = rotationChanged
        view.connect(source: source)
    }

    static func dismantleUIView(_ view: CameraPreviewView, coordinator: ()) {
        view.disconnect()
    }
}

@MainActor
final class CameraPreviewView: UIView {
    private let previewLayer = AVCaptureVideoPreviewLayer()
    private var source: CameraPreviewSource?
    private var rotationCoordinator: AVCaptureDevice.RotationCoordinator?
    private var observations: [NSKeyValueObservation] = []
    var focus: (@MainActor (CGPoint) -> Void)?
    var rotationChanged: (@MainActor (Double) -> Void)?

    init() {
        super.init(frame: .zero)
        previewLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(previewLayer)
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(focusTapped(_:))))
    }

    required init?(coder: NSCoder) { return nil }

    override func layoutSubviews() {
        super.layoutSubviews()
        previewLayer.frame = bounds
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { observeRotation() }
    }

    func connect(source: CameraPreviewSource) {
        guard self.source !== source else { return }
        self.source = source
        source.connect(to: previewLayer)
        observeRotation()
    }

    func disconnect() {
        observations.removeAll()
        rotationCoordinator = nil
        previewLayer.session = nil
        source = nil
    }

    private func observeRotation() {
        guard let source else { return }
        observations.removeAll()
        let coordinator = AVCaptureDevice.RotationCoordinator(device: source.device, previewLayer: previewLayer)
        rotationCoordinator = coordinator
        applyRotation()
        observations = [
            coordinator.observe(\.videoRotationAngleForHorizonLevelPreview, options: .new) { [weak self] _, _ in
                Task { @MainActor in self?.applyRotation() }
            },
            coordinator.observe(\.videoRotationAngleForHorizonLevelCapture, options: .new) { [weak self] _, _ in
                Task { @MainActor in self?.applyRotation() }
            }
        ]
    }

    private func applyRotation() {
        guard let coordinator = rotationCoordinator else { return }
        let angle = coordinator.videoRotationAngleForHorizonLevelPreview
        if let connection = previewLayer.connection, connection.isVideoRotationAngleSupported(angle) {
            connection.videoRotationAngle = angle
        }
        rotationChanged?(coordinator.videoRotationAngleForHorizonLevelCapture)
    }

    @objc private func focusTapped(_ recognizer: UITapGestureRecognizer) {
        let point = previewLayer.captureDevicePointConverted(fromLayerPoint: recognizer.location(in: self))
        focus?(point)
    }
}

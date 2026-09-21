import AVFoundation
import Foundation

actor AVCameraService: CameraOperating {
    nonisolated let events: AsyncStream<CameraEvent>
    private let eventContinuation: AsyncStream<CameraEvent>.Continuation
    private let session = AVCaptureSession()
    private let output = AVCapturePhotoOutput()
    private var device: AVCaptureDevice?
    private var delegates: [Int64: PhotoCaptureDelegate] = [:]
    private var observers: [CameraNotificationObserver] = []
    private var wantsToRun = false

    init() {
        let stream = AsyncStream<CameraEvent>.makeStream(bufferingPolicy: .bufferingNewest(8))
        events = stream.stream
        eventContinuation = stream.continuation
    }

    deinit { eventContinuation.finish() }

    func authorization() -> CameraAuthorization {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: .authorized
        case .denied: .denied
        case .restricted: .restricted
        case .notDetermined: .notDetermined
        @unknown default: .restricted
        }
    }

    func requestAuthorization() async -> Bool {
        await AVCaptureDevice.requestAccess(for: .video)
    }

    func start() throws -> CameraConnection {
        guard authorization() == .authorized else { throw CameraServiceError.permission }
        if device == nil { try configure() }
        guard let device else { throw CameraServiceError.noCamera }
        wantsToRun = true
        // This synchronous actor-isolated operation never runs on the UI actor.
        if !session.isRunning { session.startRunning() }
        guard session.isRunning, !session.isInterrupted else { throw CameraServiceError.notReady }
        return CameraConnection(
            previewSource: CameraPreviewSource(session: session, device: device),
            maximumZoom: min(Double(device.maxAvailableVideoZoomFactor), 3),
            flashModes: FlashSetting.allCases.filter { output.supportedFlashModes.contains($0.avMode) }
        )
    }

    func stop() {
        wantsToRun = false
        // Let an in-flight photo finish; its continuation stops the session afterward.
        if delegates.isEmpty, session.isRunning { session.stopRunning() }
    }

    func capture(request: CaptureRequest, flash: FlashSetting, rotation: Double) async throws -> Data {
        guard wantsToRun, session.isRunning, !session.isInterrupted else { throw CameraServiceError.notReady }
        guard delegates.isEmpty else { throw CameraServiceError.busy }
        guard output.supportedFlashModes.contains(flash.avMode) else { throw CameraServiceError.unsupportedFlash }

        let settings = AVCapturePhotoSettings(format: [AVVideoCodecKey: AVVideoCodecType.jpeg])
        settings.flashMode = flash.avMode
        settings.photoQualityPrioritization = .balanced
        if let connection = output.connection(with: .video), connection.isVideoRotationAngleSupported(rotation) {
            connection.videoRotationAngle = rotation
        }

        let captureID = settings.uniqueID
        let events = eventContinuation
        defer {
            delegates[captureID] = nil
            if !wantsToRun, session.isRunning { session.stopRunning() }
        }
        return try await withCheckedThrowingContinuation { continuation in
            let delegate = PhotoCaptureDelegate(continuation: continuation) {
                events.yield(.shutter(request.id))
            }
            delegates[captureID] = delegate
            output.capturePhoto(with: settings, delegate: delegate)
        }
    }

    func zoom(to factor: Double) throws -> Double {
        guard let device, factor.isFinite else { throw CameraServiceError.notReady }
        let value = min(max(factor, Double(device.minAvailableVideoZoomFactor)), min(Double(device.maxAvailableVideoZoomFactor), 3))
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        device.videoZoomFactor = value
        return value
    }

    func focus(x: Double, y: Double) throws {
        guard let device, x.isFinite, y.isFinite else { throw CameraServiceError.notReady }
        let point = CGPoint(x: min(max(x, 0), 1), y: min(max(y, 0), 1))
        try device.lockForConfiguration()
        defer { device.unlockForConfiguration() }
        if device.isFocusPointOfInterestSupported, device.isFocusModeSupported(.autoFocus) {
            device.focusPointOfInterest = point
            device.focusMode = .autoFocus
        }
        if device.isExposurePointOfInterestSupported, device.isExposureModeSupported(.autoExpose) {
            device.exposurePointOfInterest = point
            device.exposureMode = .autoExpose
        }
        device.isSubjectAreaChangeMonitoringEnabled = true
    }

    private func configure() throws {
        guard let selected = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            throw CameraServiceError.noCamera
        }
        let input = try AVCaptureDeviceInput(device: selected)
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .photo
        guard session.canAddInput(input) else { throw CameraServiceError.configuration }
        session.addInput(input)
        guard session.canAddOutput(output) else {
            session.removeInput(input)
            throw CameraServiceError.configuration
        }
        session.addOutput(output)
        output.maxPhotoQualityPrioritization = .quality
        device = selected
        observeSession()
    }

    private func observeSession() {
        let center = NotificationCenter.default
        observers = [
            CameraNotificationObserver(center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: session, queue: nil) { [weak self] _ in
                Task { await self?.interrupted() }
            }),
            CameraNotificationObserver(center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: session, queue: nil) { [weak self] _ in
                Task { await self?.recoverSession() }
            }),
            CameraNotificationObserver(center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: nil) { [weak self] notification in
                let error = notification.userInfo?[AVCaptureSessionErrorKey] as? AVError
                let message = error?.localizedDescription ?? "The camera was interrupted."
                let shouldRestart = error?.code == .mediaServicesWereReset
                Task { await self?.runtimeFailure(message, shouldRestart: shouldRestart) }
            }),
            CameraNotificationObserver(center.addObserver(forName: AVCaptureDevice.subjectAreaDidChangeNotification, object: device, queue: nil) { [weak self] _ in
                Task { await self?.resetFocus() }
            })
        ]
    }

    private func interrupted() { eventContinuation.yield(.interrupted) }

    private func recoverSession() {
        guard wantsToRun else { return }
        if !session.isRunning { session.startRunning() }
        eventContinuation.yield(session.isRunning ? .recovered : .failed("The camera could not resume. Try again."))
    }

    private func runtimeFailure(_ message: String, shouldRestart: Bool) {
        for delegate in delegates.values { delegate.finish(error: CameraServiceError.notReady) }
        eventContinuation.yield(.failed(message))
        if shouldRestart { recoverSession() }
    }

    private func resetFocus() {
        guard let device else { return }
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if device.isFocusModeSupported(.continuousAutoFocus) { device.focusMode = .continuousAutoFocus }
            if device.isExposureModeSupported(.continuousAutoExposure) { device.exposureMode = .continuousAutoExposure }
        } catch { eventContinuation.yield(.failed(error.localizedDescription)) }
    }
}

private extension FlashSetting {
    var avMode: AVCaptureDevice.FlashMode {
        switch self {
        case .off: .off
        case .auto: .auto
        case .on: .on
        }
    }
}

private final class CameraNotificationObserver: @unchecked Sendable {
    private let token: any NSObjectProtocol
    init(_ token: any NSObjectProtocol) { self.token = token }
    deinit { NotificationCenter.default.removeObserver(token) }
}

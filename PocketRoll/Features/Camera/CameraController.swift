import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class CameraController {
    private var stateMachine = CameraStateMachine()
    private(set) var shutterSequence = 0
    let development: DevelopmentController
    private(set) var film: FilmStock = .p400
    private(set) var camera: CameraDefinition = .pocket01
    private(set) var phase: CameraPhase {
        get { stateMachine.phase }
        set {
            if !stateMachine.transition(to: newValue) {
                logger.error("Rejected camera transition to \(newValue.statusLabel, privacy: .public).")
            }
        }
    }
    private(set) var previewSource: CameraPreviewSource?
    private(set) var maximumZoom = 1.0
    private(set) var zoomFactor = 1.0
    private(set) var flashModes: [FlashSetting] = [.off]
    var flash: FlashSetting = .off
    var captureRotation = 90.0

    @ObservationIgnored private let hardware: any CameraOperating
    @ObservationIgnored private let originals: any OriginalPhotoStoring
    @ObservationIgnored private var eventTask: Task<Void, Never>?
    @ObservationIgnored private var lifecycleID = UUID()
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private let feedback: any CaptureFeedbackProviding
    @ObservationIgnored private var lastFeedbackCaptureID: UUID?
    @ObservationIgnored private let logger = Logger(subsystem: "com.endriartono.pocketroll", category: "CameraState")

    init(hardware: any CameraOperating = AVCameraService(), originals: any OriginalPhotoStoring = OriginalPhotoStore(), feedback: (any CaptureFeedbackProviding)? = nil, development: DevelopmentController? = nil) {
        self.hardware = hardware
        self.originals = originals
        self.feedback = feedback ?? CaptureFeedbackService()
        self.development = development ?? DevelopmentController()
    }

    deinit { eventTask?.cancel() }

    func setActive(_ active: Bool) async {
        isActive = active
        lifecycleID = UUID()
        if active {
            observeEvents()
            if case .developing = phase { development.resume() }
            await openCamera()
        } else {
            development.pause()
            feedback.suspend()
            if !phase.ownsPhoto { phase = .suspended }
            await hardware.stop()
        }
    }

    func openCamera() async {
        guard isActive, !phase.ownsPhoto else { return }
        let request = UUID()
        lifecycleID = request
        phase = .booting
        let permission = await hardware.authorization()
        guard isActive, lifecycleID == request else { return }
        guard permission == .authorized else {
            phase = .permissionRequired(permission)
            return
        }
        do {
            let connection = try await hardware.start()
            guard isActive, lifecycleID == request else {
                if !isActive { await hardware.stop() }
                return
            }
            previewSource = connection.previewSource
            maximumZoom = min(connection.maximumZoom, camera.maximumZoom)
            flashModes = connection.flashModes
            if !flashModes.contains(flash) { flash = .off }
            zoomFactor = try await hardware.zoom(to: zoomFactor)
            guard isActive, lifecycleID == request, phase == .booting else { return }
            phase = .ready
            logger.notice("[DEBUG-CM-AUDIO] before feedback prepare")
            feedback.prepare()
            logger.notice("[DEBUG-CM-AUDIO] after feedback prepare")
        } catch {
            if isActive, lifecycleID == request { phase = .error(error.localizedDescription) }
        }
    }

    func requestPermission() async {
        guard case .permissionRequired(.notDetermined) = phase else { return }
        _ = await hardware.requestAuthorization()
        await openCamera()
    }

    func capture() async {
        guard isActive, phase.allowsCapture else { return }
        let request = CaptureRequest()
        phase = .capturing(request)
        do {
            let data = try await hardware.capture(request: request, flash: flash, rotation: captureRotation)
            guard !data.isEmpty else { throw CameraServiceError.emptyCapture }
            let pending = PendingCapture(data: data, id: request.id, createdAt: request.createdAt, film: film)
            phase = .processing(pending)
            await preserve(pending)
        } catch {
            phase = isActive ? .error(error.localizedDescription) : .suspended
        }
    }

    func retrySave() async {
        guard case let .saveFailed(pending, _) = phase else { return }
        phase = .processing(pending)
        await preserve(pending)
    }

    func nextPhoto() async {
        guard case .revealed = phase else { return }
        phase = .suspended
        await openCamera()
    }

    func selectFilm(_ stock: FilmStock) {
        guard case .revealed = phase, camera.stocks.contains(stock) else { return }
        film = stock
    }

    @discardableResult
    func selectCamera(_ id: CameraDefinition.ID) -> Bool {
        guard !phase.ownsPhoto, let selected = CameraDefinition.available.first(where: { $0.id == id }) else { return false }
        camera = selected
        if !selected.stocks.contains(film) { film = selected.defaultStock }
        zoomFactor = min(zoomFactor, selected.maximumZoom)
        return true
    }

    func finishEjection(for id: UUID) {
        guard case .ejecting(let photo) = phase, photo.id == id else { return }
        phase = .developing(photo)
        development.begin(active: isActive) { [weak self] in
            guard let self, case .developing(let current) = self.phase, current.id == id else { return }
            self.phase = .revealed(current)
        }
    }

    func setZoom(_ value: Double) async {
        guard phase == .ready else { return }
        do { zoomFactor = try await hardware.zoom(to: value) }
        catch {
            if phase == .ready { phase = .error(error.localizedDescription) }
        }
    }

    func focus(x: Double, y: Double) async {
        guard phase == .ready else { return }
        phase = .focusing
        do {
            try await hardware.focus(x: x, y: y)
            if phase == .focusing { phase = isActive ? .ready : .suspended }
        } catch {
            if phase == .focusing { phase = .error(error.localizedDescription) }
        }
    }

    private func preserve(_ pending: PendingCapture) async {
        do {
            let photo = try await originals.save(pending)
            await hardware.stop()
            phase = .ejecting(photo)
        } catch {
            await hardware.stop()
            phase = .saveFailed(pending, error.localizedDescription)
        }
    }

    private func observeEvents() {
        guard eventTask == nil else { return }
        let events = hardware.events
        eventTask = Task { [weak self] in
            for await event in events {
                guard !Task.isCancelled else { return }
                self?.receive(event)
            }
        }
    }

    private func receive(_ event: CameraEvent) {
        guard isActive else { return }
        if case .shutter(let id) = event {
            guard phase.activeCaptureID == id, lastFeedbackCaptureID != id else { return }
            lastFeedbackCaptureID = id
            shutterSequence += 1
            feedback.shutter()
            return
        }
        guard !phase.ownsPhoto else { return }
        switch event {
        case .shutter: break
        case .interrupted: phase = .interrupted
        case .recovered:
            switch phase {
            case .interrupted, .error: phase = .ready
            default: break
            }
        case .failed(let message): phase = .error(message)
        }
    }
}

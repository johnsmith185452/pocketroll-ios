import Foundation
import Observation

@MainActor
@Observable
final class CameraController {
    private(set) var phase: CameraPhase = .booting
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

    init(hardware: any CameraOperating = AVCameraService(), originals: any OriginalPhotoStoring = OriginalPhotoStore()) {
        self.hardware = hardware
        self.originals = originals
    }

    deinit { eventTask?.cancel() }

    func setActive(_ active: Bool) async {
        isActive = active
        lifecycleID = UUID()
        if active {
            observeEvents()
            await openCamera()
        } else {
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
            maximumZoom = connection.maximumZoom
            flashModes = connection.flashModes
            if !flashModes.contains(flash) { flash = .off }
            zoomFactor = try await hardware.zoom(to: zoomFactor)
            guard isActive, lifecycleID == request, phase == .booting else { return }
            phase = .ready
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
        phase = .capturing
        do {
            let data = try await hardware.capture(flash: flash, rotation: captureRotation)
            let pending = PendingCapture(data: data)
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
            phase = .revealed(photo)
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
        guard isActive, !phase.ownsPhoto else { return }
        switch event {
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

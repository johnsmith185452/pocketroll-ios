import Foundation
import XCTest
@testable import PocketRoll

@MainActor
final class CameraControllerTests: XCTestCase {
    func testBackgroundDuringSaveKeepsOriginalAndDefersDevelopmentUntilActive() async {
        let store = SuspendedOriginalStore()
        let controller = CameraController(hardware: TestCamera(), originals: store)
        await controller.setActive(true)
        let capture = Task { await controller.capture() }
        await store.waitUntilSaving()
        await controller.setActive(false)
        XCTAssertTrue(controller.phase.ownsPhoto)
        await store.finishSaving()
        await capture.value
        guard case .ejecting(let photo) = controller.phase else { return XCTFail("Backgrounding must preserve the saved print.") }
        controller.finishEjection(for: photo.id)
        controller.development.advance(seconds: 30)
        XCTAssertEqual(controller.development.progress.value, 0)
        await controller.setActive(true)
        controller.development.advance(seconds: 12)
        XCTAssertEqual(controller.phase, .revealed(photo))
    }

    func testBackgroundDuringStartupCannotPublishLateReadyState() async {
        let hardware = TestCamera(pauseStart: true)
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore())
        let opening = Task { await controller.setActive(true) }
        await hardware.waitUntilStarting()
        await controller.setActive(false)
        await hardware.finishStarting()
        await opening.value
        XCTAssertEqual(controller.phase, .suspended)
        await controller.capture()
        let captures = await hardware.captureCount
        XCTAssertEqual(captures, 0)
    }

    func testShelfSelectionRejectsUnknownCamerasWithoutChangingCaptureState() async {
        let controller = CameraController(hardware: TestCamera(), originals: TestOriginalStore())
        await controller.setActive(true)
        XCTAssertFalse(controller.selectCamera("unimplemented-camera"))
        XCTAssertEqual(controller.phase, .ready)
        XCTAssertEqual(controller.camera, .pocket01)
        XCTAssertTrue(controller.selectCamera(CameraDefinition.pocket01.id))
        await controller.capture()
        XCTAssertFalse(controller.selectCamera(CameraDefinition.pocket01.id))
        guard case .ejecting = controller.phase else { return XCTFail("Shelf selection must not discard a print.") }
    }

    func testSelectingTheCurrentCameraPreservesItsCompatibleFilm() async {
        let controller = CameraController(hardware: TestCamera(), originals: TestOriginalStore())
        await controller.setActive(true)
        await controller.capture()
        guard case .ejecting(let photo) = controller.phase else { return XCTFail("Expected captured print.") }
        controller.finishEjection(for: photo.id)
        controller.development.advance(seconds: 12)
        controller.selectFilm(.milk)
        await controller.nextPhoto()
        await controller.setActive(false)
        XCTAssertTrue(controller.selectCamera(CameraDefinition.pocket01.id))
        XCTAssertEqual(controller.film, .milk)
        await controller.setActive(true)
        XCTAssertEqual(controller.phase, .ready)
        XCTAssertLessThanOrEqual(controller.maximumZoom, controller.camera.maximumZoom)
    }

    func testDeniedPermissionNeverStartsHardware() async {
        let hardware = TestCamera(permission: .denied)
        let feedback = RecordingFeedback()
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore(), feedback: feedback)
        await controller.setActive(true)
        XCTAssertEqual(controller.phase, .permissionRequired(.denied))
        let starts = await hardware.startCount
        XCTAssertEqual(starts, 0)
        XCTAssertFalse(controller.phase.allowsCapture)
        XCTAssertEqual(feedback.prepareCount, 0)
    }

    func testUndeterminedPermissionWaitsForExplicitRequest() async {
        let hardware = TestCamera(permission: .notDetermined)
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore())
        await controller.setActive(true)
        XCTAssertEqual(controller.phase, .permissionRequired(.notDetermined))
        let before = await hardware.permissionRequests
        XCTAssertEqual(before, 0)
        await controller.requestPermission()
        XCTAssertEqual(controller.phase, .ready)
        let after = await hardware.permissionRequests
        XCTAssertEqual(after, 1)
    }

    func testFailedSaveRetainsBytesAndRetriesWithoutRecapturing() async {
        let hardware = TestCamera()
        let store = TestOriginalStore(failures: 1)
        let controller = CameraController(hardware: hardware, originals: store)
        await controller.setActive(true)
        await controller.capture()
        guard case .saveFailed(let pending, _) = controller.phase else {
            return XCTFail("A failed save must retain the pending original.")
        }
        XCTAssertEqual(pending.data, Data([1, 2, 3]))
        await controller.setActive(false)
        XCTAssertTrue(controller.phase.ownsPhoto)
        await controller.setActive(true)
        await controller.retrySave()
        controller.finishEjection(for: pending.id)
        controller.development.advance(seconds: 12)
        guard case .revealed(let photo) = controller.phase else {
            return XCTFail("The retry should finish the same capture.")
        }
        XCTAssertEqual(photo.id, pending.id)
        let captures = await hardware.captureCount
        XCTAssertEqual(captures, 1)
    }

    func testDevelopmentPausesInBackgroundAndRetainsTheSamePhoto() async {
        let controller = CameraController(hardware: TestCamera(), originals: TestOriginalStore())
        await controller.setActive(true)
        await controller.capture()
        guard case .ejecting(let photo) = controller.phase else { return XCTFail("Expected saved print.") }
        controller.finishEjection(for: UUID())
        XCTAssertEqual(controller.phase, .ejecting(photo))
        controller.finishEjection(for: photo.id)
        controller.development.advance(seconds: 2)
        let progress = controller.development.progress.value
        await controller.setActive(false)
        controller.development.advance(seconds: 30)
        XCTAssertEqual(controller.development.progress.value, progress)
        XCTAssertEqual(controller.phase, .developing(photo))
        await controller.setActive(true)
        controller.development.advance(seconds: 12)
        XCTAssertEqual(controller.phase, .revealed(photo))
    }

    func testDuplicateShutterRequestCannotStartWhileSaving() async {
        let hardware = TestCamera()
        let store = SuspendedOriginalStore()
        let controller = CameraController(hardware: hardware, originals: store)
        await controller.setActive(true)
        let first = Task { await controller.capture() }
        await store.waitUntilSaving()
        await controller.capture()
        let captures = await hardware.captureCount
        XCTAssertEqual(captures, 1)
        XCTAssertFalse(controller.phase.allowsCapture)
        await store.finishSaving()
        await first.value
        XCTAssertTrue(controller.phase.ownsPhoto)
    }

    func testBackgroundStopsCameraAndDoesNotAllowCapture() async {
        let hardware = TestCamera()
        let feedback = RecordingFeedback()
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore(), feedback: feedback)
        await controller.setActive(true)
        await controller.setActive(false)
        await controller.capture()
        XCTAssertEqual(controller.phase, .suspended)
        let stops = await hardware.stopCount
        let captures = await hardware.captureCount
        XCTAssertEqual(stops, 1)
        XCTAssertEqual(captures, 0)
        XCTAssertEqual(feedback.prepareCount, 1)
        XCTAssertEqual(feedback.suspendCount, 1)
    }

    func testInterruptionDuringStartupIsNotOverwrittenByLateStartupResult() async {
        let hardware = TestCamera(pauseStart: true)
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore())
        let activation = Task { await controller.setActive(true) }
        await hardware.waitUntilStarting()
        await hardware.interrupt()
        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(5))
        while controller.phase != .interrupted, clock.now < deadline { await Task.yield() }
        XCTAssertEqual(controller.phase, .interrupted)
        await hardware.finishStarting()
        await activation.value
        XCTAssertEqual(controller.phase, .interrupted)
        XCTAssertFalse(controller.phase.allowsCapture)
    }
}

@MainActor
private final class RecordingFeedback: CaptureFeedbackProviding {
    private(set) var prepareCount = 0
    private(set) var suspendCount = 0
    func prepare() { prepareCount += 1 }
    func shutter() {}
    func suspend() { suspendCount += 1 }
}

private actor TestCamera: CameraOperating {
    nonisolated let events: AsyncStream<CameraEvent>
    private let eventContinuation: AsyncStream<CameraEvent>.Continuation
    private var permission: CameraAuthorization
    private let pauseStart: Bool
    private var startWaiter: CheckedContinuation<Void, Never>?
    private var startingWaiter: CheckedContinuation<Void, Never>?
    private(set) var startCount = 0
    private(set) var stopCount = 0
    private(set) var captureCount = 0
    private(set) var permissionRequests = 0

    init(permission: CameraAuthorization = .authorized, pauseStart: Bool = false) {
        self.permission = permission
        self.pauseStart = pauseStart
        let stream = AsyncStream<CameraEvent>.makeStream()
        events = stream.stream
        eventContinuation = stream.continuation
    }
    func authorization() -> CameraAuthorization { permission }
    func requestAuthorization() -> Bool {
        permissionRequests += 1
        permission = .authorized
        return true
    }
    func start() async -> CameraConnection {
        startCount += 1
        startingWaiter?.resume()
        startingWaiter = nil
        if pauseStart { await withCheckedContinuation { startWaiter = $0 } }
        return CameraConnection(previewSource: nil, maximumZoom: 3, flashModes: [.off])
    }
    func waitUntilStarting() async {
        if startCount > 0 { return }
        await withCheckedContinuation { startingWaiter = $0 }
    }
    func interrupt() { eventContinuation.yield(.interrupted) }
    func finishStarting() {
        startWaiter?.resume()
        startWaiter = nil
    }
    func stop() { stopCount += 1 }
    func capture(request: CaptureRequest, flash: FlashSetting, rotation: Double) -> Data {
        captureCount += 1
        return Data([1, 2, 3])
    }
    func zoom(to factor: Double) -> Double { factor }
    func focus(x: Double, y: Double) {}
}

private enum TestStoreError: Error { case full }

private actor TestOriginalStore: OriginalPhotoStoring {
    private var failures: Int
    init(failures: Int = 0) { self.failures = failures }
    func save(_ capture: PendingCapture) throws -> CapturedPhoto {
        if failures > 0 {
            failures -= 1
            throw TestStoreError.full
        }
        return CapturedPhoto(id: capture.id, createdAt: capture.createdAt, originalURL: URL(fileURLWithPath: "/test/original.jpg"))
    }
}

private actor SuspendedOriginalStore: OriginalPhotoStoring {
    private var saving = false
    private var startedWaiter: CheckedContinuation<Void, Never>?
    private var finishWaiter: CheckedContinuation<Void, Never>?

    func waitUntilSaving() async {
        if saving { return }
        await withCheckedContinuation { startedWaiter = $0 }
    }

    func save(_ capture: PendingCapture) async -> CapturedPhoto {
        saving = true
        startedWaiter?.resume()
        startedWaiter = nil
        await withCheckedContinuation { finishWaiter = $0 }
        return CapturedPhoto(id: capture.id, createdAt: capture.createdAt, originalURL: URL(fileURLWithPath: "/test/original.jpg"))
    }

    func finishSaving() {
        finishWaiter?.resume()
        finishWaiter = nil
    }
}

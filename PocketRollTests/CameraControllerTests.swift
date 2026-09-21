import Foundation
import XCTest
@testable import PocketRoll

@MainActor
final class CameraControllerTests: XCTestCase {
    func testDeniedPermissionNeverStartsHardware() async {
        let hardware = TestCamera(permission: .denied)
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore())
        await controller.setActive(true)
        XCTAssertEqual(controller.phase, .permissionRequired(.denied))
        let starts = await hardware.startCount
        XCTAssertEqual(starts, 0)
        XCTAssertFalse(controller.phase.allowsCapture)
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
        guard case .revealed(let photo) = controller.phase else {
            return XCTFail("The retry should finish the same capture.")
        }
        XCTAssertEqual(photo.id, pending.id)
        let captures = await hardware.captureCount
        XCTAssertEqual(captures, 1)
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
        let controller = CameraController(hardware: hardware, originals: TestOriginalStore())
        await controller.setActive(true)
        await controller.setActive(false)
        await controller.capture()
        XCTAssertEqual(controller.phase, .suspended)
        let stops = await hardware.stopCount
        let captures = await hardware.captureCount
        XCTAssertEqual(stops, 1)
        XCTAssertEqual(captures, 0)
    }
}

private actor TestCamera: CameraOperating {
    nonisolated let events = AsyncStream<CameraEvent> { _ in }
    private var permission: CameraAuthorization
    private(set) var startCount = 0
    private(set) var stopCount = 0
    private(set) var captureCount = 0
    private(set) var permissionRequests = 0

    init(permission: CameraAuthorization = .authorized) { self.permission = permission }
    func authorization() -> CameraAuthorization { permission }
    func requestAuthorization() -> Bool {
        permissionRequests += 1
        permission = .authorized
        return true
    }
    func start() -> CameraConnection {
        startCount += 1
        return CameraConnection(previewSource: nil, maximumZoom: 3, flashModes: [.off])
    }
    func stop() { stopCount += 1 }
    func capture(flash: FlashSetting, rotation: Double) -> Data {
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

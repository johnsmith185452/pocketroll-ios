import Foundation
import XCTest
@testable import PocketRoll

final class CameraStateMachineTests: XCTestCase {
    func testCannotCaptureBeforeReadyOrCaptureTwice() {
        var machine = CameraStateMachine()
        let request = CaptureRequest()
        XCTAssertFalse(machine.transition(to: .capturing(request)))
        XCTAssertTrue(machine.transition(to: .ready))
        XCTAssertTrue(machine.transition(to: .capturing(request)))
        XCTAssertFalse(machine.transition(to: .capturing(CaptureRequest())))
        XCTAssertEqual(machine.phase, .capturing(request))
    }

    func testCannotDiscardPendingOriginalByReturningToReady() {
        let request = CaptureRequest()
        let pending = PendingCapture(data: Data([1]), id: request.id, createdAt: request.createdAt)
        var machine = processing(request, pending)
        XCTAssertFalse(machine.transition(to: .ready))
        XCTAssertFalse(machine.transition(to: .suspended))
        XCTAssertEqual(machine.phase, .processing(pending))
    }

    func testCaptureAndSavedPhotoMustKeepTheSameIdentity() {
        let request = CaptureRequest()
        var machine = CameraStateMachine()
        XCTAssertTrue(machine.transition(to: .ready))
        XCTAssertTrue(machine.transition(to: .capturing(request)))
        XCTAssertFalse(machine.transition(to: .processing(PendingCapture(data: Data([1])))))
        let pending = PendingCapture(data: Data([1]), id: request.id, createdAt: request.createdAt)
        XCTAssertTrue(machine.transition(to: .processing(pending)))
        let unrelated = CapturedPhoto(id: UUID(), createdAt: request.createdAt, originalURL: URL(fileURLWithPath: "/test/original.jpg"))
        XCTAssertFalse(machine.transition(to: .ejecting(unrelated)))
    }

    func testSaveRetryPreservesOriginalThroughToReveal() {
        let request = CaptureRequest()
        let pending = PendingCapture(data: Data([1]), id: request.id, createdAt: request.createdAt)
        var machine = processing(request, pending)
        XCTAssertTrue(machine.transition(to: .saveFailed(pending, "Disk full")))
        XCTAssertFalse(machine.transition(to: .processing(PendingCapture(data: Data([9])))))
        XCTAssertTrue(machine.transition(to: .processing(pending)))
        let photo = CapturedPhoto(id: request.id, createdAt: request.createdAt, originalURL: URL(fileURLWithPath: "/test/original.jpg"))
        XCTAssertTrue(machine.transition(to: .ejecting(photo)))
        XCTAssertFalse(machine.transition(to: .suspended))
        let unrelated = CapturedPhoto(id: UUID(), createdAt: request.createdAt, originalURL: photo.originalURL)
        XCTAssertFalse(machine.transition(to: .developing(unrelated)))
        XCTAssertFalse(machine.transition(to: .revealed(unrelated)))
        XCTAssertFalse(machine.transition(to: .revealed(photo)))
        XCTAssertTrue(machine.transition(to: .developing(photo)))
        XCTAssertFalse(machine.transition(to: .suspended))
        XCTAssertTrue(machine.transition(to: .revealed(photo)))
        XCTAssertTrue(machine.transition(to: .suspended))
    }

    private func processing(_ request: CaptureRequest, _ pending: PendingCapture) -> CameraStateMachine {
        var machine = CameraStateMachine()
        _ = machine.transition(to: .ready)
        _ = machine.transition(to: .capturing(request))
        _ = machine.transition(to: .processing(pending))
        return machine
    }
}

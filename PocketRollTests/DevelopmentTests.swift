import XCTest
@testable import PocketRoll

final class DevelopmentProgressTests: XCTestCase {
    func testWaitingCompletesWithoutOtherInput() {
        var progress = DevelopmentProgress()
        progress.advance(seconds: 6, holding: false)
        XCTAssertGreaterThan(progress.value, 0)
        XCTAssertFalse(progress.isComplete)
        progress.advance(seconds: 6, holding: false)
        XCTAssertEqual(progress.value, 1)
    }

    func testHoldingAcceleratesAndAllInputsRemainBounded() {
        var waiting = DevelopmentProgress()
        var held = DevelopmentProgress()
        waiting.advance(seconds: 2, holding: false)
        held.advance(seconds: 2, holding: true)
        XCTAssertGreaterThan(held.value, waiting.value)
        for _ in 0..<100 { held.shake(); held.boost() }
        held.advance(seconds: .greatestFiniteMagnitude, holding: true)
        XCTAssertEqual(held.value, 1)
    }

    func testInvalidElapsedTimeCannotPoisonOrReverseProgress() {
        var progress = DevelopmentProgress()
        progress.advance(seconds: 1, holding: false)
        let before = progress.value
        for invalid in [Double.nan, .infinity, -.infinity, -10, 0] {
            progress.advance(seconds: invalid, holding: true)
        }
        XCTAssertEqual(progress.value, before)
    }

    func testShakeRequiresReleaseAndCooldownInsteadOfBoostingEverySample() {
        var detector = ShakeDetector()
        XCTAssertTrue(detector.sample(acceleration: 1.2, seconds: 0.05))
        XCTAssertFalse(detector.sample(acceleration: 1.5, seconds: 1))
        XCTAssertFalse(detector.sample(acceleration: 0.1, seconds: 0.05))
        XCTAssertTrue(detector.sample(acceleration: 1.2, seconds: 0.05))
        XCTAssertFalse(detector.sample(acceleration: 0.1, seconds: 0.05))
        XCTAssertFalse(detector.sample(acceleration: 1.2, seconds: 0.05))
        XCTAssertTrue(detector.sample(acceleration: 1.2, seconds: 0.4))
    }

    func testMissingOrInvalidMotionNeverGeneratesAShake() {
        var detector = ShakeDetector()
        for invalid in [nil, Double.nan, .infinity, -1, 0.1] {
            XCTAssertFalse(detector.sample(acceleration: invalid, seconds: 0.05))
        }
    }
}

@MainActor
final class DevelopmentControllerTests: XCTestCase {
    func testPauseStopsMotionAndDropsHeldInputWhilePreservingProgress() {
        let motion = TestDevelopmentMotion()
        let controller = DevelopmentController(motion: motion)
        controller.begin(active: true) {}
        controller.setHolding(true)
        controller.advance(seconds: 1)
        let before = controller.progress.value
        controller.pause()
        controller.advance(seconds: 50)
        controller.boost()
        XCTAssertEqual(controller.progress.value, before)
        XCTAssertFalse(controller.isHolding)
        XCTAssertFalse(motion.running)
        controller.resume()
        XCTAssertTrue(motion.running)
        XCTAssertFalse(controller.isHolding)
        controller.pause()
    }

    func testCompletionOccursOnceAndCleansUpSampling() {
        let motion = TestDevelopmentMotion()
        let controller = DevelopmentController(motion: motion)
        var completions = 0
        controller.begin(active: true) { completions += 1 }
        controller.advance(seconds: 12)
        controller.boost()
        controller.advance(seconds: 12)
        controller.resume()
        XCTAssertEqual(completions, 1)
        XCTAssertFalse(controller.isRunning)
        XCTAssertFalse(motion.running)
    }

    func testOptionalMotionCanBeDisabledDuringDevelopment() {
        let motion = TestDevelopmentMotion()
        let controller = DevelopmentController(motion: motion)
        controller.begin(active: true) {}
        controller.shakeEnabled = false
        XCTAssertFalse(motion.running)
        motion.acceleration = 2
        controller.advance(seconds: 6)
        XCTAssertEqual(controller.progress.value, 0.5, accuracy: 0.001)
        controller.shakeEnabled = true
        XCTAssertTrue(motion.running)
        controller.advance(seconds: 0.05)
        XCTAssertGreaterThan(controller.progress.value, 0.52)
        controller.pause()
    }

    func testStartingWhileInactiveDefersSamplingUntilResume() {
        let motion = TestDevelopmentMotion()
        let controller = DevelopmentController(motion: motion)
        controller.begin(active: false) {}
        controller.advance(seconds: 30)
        XCTAssertEqual(controller.progress.value, 0)
        XCTAssertFalse(motion.running)
        controller.resume()
        XCTAssertTrue(motion.running)
        controller.pause()
    }
}

@MainActor
private final class TestDevelopmentMotion: DevelopmentMotionReading {
    var running = false
    var acceleration: Double?
    func start() { running = true }
    func stop() { running = false }
}

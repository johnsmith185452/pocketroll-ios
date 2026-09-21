import XCTest

final class PhotoEjectionTests: XCTestCase {
    @MainActor
    func testSimulatedCaptureEjectsAndReturnsToCamera() {
        verifyEjection(reduceMotion: false)
    }

    @MainActor
    func testSimulatedCaptureSupportsReduceMotion() {
        verifyEjection(reduceMotion: true)
    }

    @MainActor
    private func verifyEjection(reduceMotion: Bool) {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera"]
        if reduceMotion { app.launchArguments.append("--ui-test-reduce-motion") }
        app.launch()
        XCTAssertTrue(app.staticTexts["camera.fixtureLabel"].waitForExistence(timeout: 10))
        let shutter = app.buttons["camera.shutter"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
        shutter.tap()
        XCTAssertTrue(app.buttons["photo.next"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.otherElements["photo.print"].exists)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = reduceMotion ? "SIMULATED print - Reduce Motion" : "SIMULATED print - ejection completed"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.buttons["photo.next"].tap()
        let readyAgain = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [readyAgain], timeout: 10), .completed)
    }
}

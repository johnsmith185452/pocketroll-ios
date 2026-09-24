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
        for exposure in 1...(reduceMotion ? 1 : 3) {
            let shutter = app.buttons["camera.shutter"]
            let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: shutter)
            XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 10), .completed)
            shutter.tap()
            if reduceMotion {
                let hold = app.buttons["develop.hold"]
                XCTAssertTrue(hold.waitForExistence(timeout: 10))
                let developing = XCTAttachment(screenshot: app.screenshot())
                developing.name = "SIMULATED developing print - Reduce Motion"
                developing.lifetime = .keepAlways
                add(developing)
                hold.press(forDuration: 2)
            }
            let next = app.buttons["photo.next"]
            guard next.waitForExistence(timeout: 25) else {
                XCTFail("Capture \(exposure) did not reach the next-photo action.\n\(app.debugDescription)")
                return
            }
            XCTAssertTrue(app.otherElements["photo.print"].exists)
            XCTAssertTrue(app.buttons["photo.save"].exists)
            XCTAssertTrue(app.buttons["photo.share"].exists)
            XCTAssertTrue(app.frame.contains(next.frame), "Next photo should be visible without scrolling.")
            if reduceMotion {
                for stock in ["P400", "MILK", "MONO"] {
                    app.buttons["film.\(stock)"].tap()
                    XCTAssertTrue(app.images["photo.preview.\(stock)"].waitForExistence(timeout: 10))
                    let film = XCTAttachment(screenshot: app.screenshot())
                    film.name = "SIMULATED \(stock) film"
                    film.lifetime = .keepAlways
                    add(film)
                }
            }
            if exposure == 1 {
                let attachment = XCTAttachment(screenshot: app.screenshot())
                attachment.name = reduceMotion ? "SIMULATED print - Reduce Motion" : "SIMULATED print - ejection completed"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            next.tap()
            let readyAgain = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: shutter)
            XCTAssertEqual(XCTWaiter.wait(for: [readyAgain], timeout: 10), .completed)
        }
    }
}

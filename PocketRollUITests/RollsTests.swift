import XCTest

final class RollsTests: XCTestCase {
    @MainActor
    func testCaptureFilmFavoriteRelaunchAndDelete() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-reduce-motion", "--ui-test-library", UUID().uuidString]
        app.launch()
        let shutter = app.buttons["camera.shutter"]
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
        shutter.tap()
        XCTAssertTrue(app.buttons["photo.next"].waitForExistence(timeout: 25))
        app.buttons["film.MILK"].tap()
        XCTAssertTrue(app.images["photo.preview.MILK"].waitForExistence(timeout: 10))
        app.buttons["camera.rolls"].tap()
        let print = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'rolls.photo.'")).firstMatch
        XCTAssertTrue(print.waitForExistence(timeout: 10))
        attach(app, name: "SIMULATED Rolls contact sheet")
        print.tap()
        let favorite = app.buttons["photo.favorite"]
        scrollTo(favorite, in: app)
        favorite.tap()
        let saved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == 'Favorite'"), object: favorite)
        XCTAssertEqual(XCTWaiter.wait(for: [saved], timeout: 10), .completed)
        attach(app, name: "SIMULATED Rolls print detail")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["camera.rolls"].waitForExistence(timeout: 15))
        app.buttons["camera.rolls"].tap()
        XCTAssertTrue(print.waitForExistence(timeout: 10))
        XCTAssertTrue(print.label.contains("MILK"))
        XCTAssertTrue(print.label.contains("favorite"))
        print.tap()
        let delete = app.buttons["photo.delete"]
        scrollTo(delete, in: app)
        XCTAssertGreaterThanOrEqual(delete.frame.height, 44)
        delete.tap()
        let confirmation = app.buttons["Delete original and copies"]
        guard confirmation.waitForExistence(timeout: 10) else { return XCTFail(app.debugDescription) }
        confirmation.tap()
        XCTAssertTrue(app.otherElements["rolls.empty"].waitForExistence(timeout: 10))
        attach(app, name: "SIMULATED empty Rolls after deletion")
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["camera.rolls"].waitForExistence(timeout: 15))
        app.buttons["camera.rolls"].tap()
        XCTAssertTrue(app.otherElements["rolls.empty"].waitForExistence(timeout: 10))
        app.buttons["rolls.close"].tap()
        XCTAssertTrue(shutter.waitForExistence(timeout: 10))
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        let detail = app.scrollViews["photo.detail.scroll"]
        XCTAssertTrue(detail.waitForExistence(timeout: 10))
        // Actions follow the portrait print. Exercise the actual foreground scroller before
        // trusting accessibility geometry during a freshly pushed navigation transition.
        detail.swipeUp()
        for _ in 0..<5 {
            if element.exists && element.isHittable && element.frame.height >= 44 && app.frame.insetBy(dx: 0, dy: 44).contains(element.frame) { return }
            if element.exists && element.frame.minY < 44 { detail.swipeDown() }
            else { detail.swipeUp() }
        }
        XCTAssertTrue(element.isHittable)
        XCTAssertTrue(app.frame.insetBy(dx: 0, dy: 44).contains(element.frame))
    }

    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

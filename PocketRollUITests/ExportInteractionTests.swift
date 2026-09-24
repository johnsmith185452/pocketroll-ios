import XCTest

final class ExportInteractionTests: XCTestCase {
    @MainActor
    func testNativeShareSheetCanCopyAPrintAndReturnWithoutPhotosPermission() {
        let app = cameraApp()
        app.launch()
        capture(app)
        let share = app.buttons["photo.share"]
        XCTAssertTrue(share.waitForExistence(timeout: 25))
        reveal(share, in: app)
        share.tap()
        // The native iOS activity collection exposes actions as cells, not app buttons.
        let copy = app.cells["Copy"]
        let appeared = copy.waitForExistence(timeout: 20)
        attach(app, named: "Native print share sheet")
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Native share App UI hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        guard appeared else { return XCTFail("The native activity sheet must offer Copy for the exported JPEG.") }
        copy.tap()
        let returned = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: share)
        XCTAssertEqual(XCTWaiter.wait(for: [returned], timeout: 15), .completed)
        XCTAssertEqual(app.alerts.count, 0)
        XCTAssertTrue(app.buttons["photo.next"].exists)
    }

    @MainActor
    func testDevelopedPrintActionsRemainReachableAtLargestTextSize() {
        let app = cameraApp()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        capture(app)
        let save = app.buttons["photo.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 25))
        reveal(save, in: app)
        XCTAssertTrue(save.isHittable)
        XCTAssertGreaterThanOrEqual(save.frame.height, 44)
        attach(app, named: "Largest text developed print export")
        let next = app.buttons["photo.next"]
        reveal(next, in: app)
        XCTAssertTrue(next.isHittable)
        next.tap()
        let shutter = app.buttons["camera.shutter"]
        reveal(shutter, in: app)
        let resumed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [resumed], timeout: 15), .completed)
    }

    @MainActor
    private func cameraApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-reduce-motion", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        return app
    }

    @MainActor
    private func capture(_ app: XCUIApplication) {
        let shutter = app.buttons["camera.shutter"]
        XCTAssertTrue(shutter.waitForExistence(timeout: 15))
        reveal(shutter, in: app)
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 15), .completed)
        shutter.tap()
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<12 {
            if element.exists && app.frame.insetBy(dx: 0, dy: 44).contains(element.frame) { return }
            if element.exists && element.frame.minY < app.frame.minY + 44 { app.scrollViews["camera.scroll"].swipeDown() }
            else { app.scrollViews["camera.scroll"].swipeUp() }
        }
        XCTAssertTrue(app.frame.insetBy(dx: 0, dy: 44).contains(element.frame), "The control must be reachable inside the screen.")
    }

    @MainActor
    private func attach(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}

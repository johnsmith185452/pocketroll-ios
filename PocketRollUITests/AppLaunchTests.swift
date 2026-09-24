import XCTest

final class AppLaunchTests: XCTestCase {
    @MainActor
    func testCameraLaunchesWithoutAutomaticallyRequestingPermissions() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["app.brand"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["camera.notice"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.alerts.count, 0)
        XCTAssertTrue(app.buttons["camera.shutter"].exists)
        XCTAssertFalse(app.buttons["camera.shutter"].isEnabled)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Pocket 01 camera shell"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    @MainActor
    func testCameraControlsRemainReachableWithAccessibilityText() {
        let app = XCUIApplication()
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        app.launch()
        XCTAssertTrue(app.staticTexts["app.brand"].waitForExistence(timeout: 10))
        let header = XCTAttachment(screenshot: app.screenshot())
        header.name = "Accessibility text header"
        header.lifetime = .keepAlways
        add(header)
        let shutter = app.buttons["camera.shutter"]
        // The largest text size can need more than one gesture. Check geometry, not swipe count.
        for _ in 0..<5 {
            if shutter.exists && app.frame.contains(shutter.frame) { break }
            app.scrollViews["camera.scroll"].swipeUp()
        }
        XCTAssertTrue(app.buttons["camera.shutter"].exists)
        XCTAssertTrue(app.frame.contains(app.buttons["camera.shutter"].frame))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Accessibility text camera shell"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}

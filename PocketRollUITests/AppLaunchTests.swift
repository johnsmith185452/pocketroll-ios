import XCTest

final class AppLaunchTests: XCTestCase {
    @MainActor
    func testFoundationLaunchesWithoutRequestingPermissions() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["app.brand"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["app.foundationStatus"].exists)
        XCTAssertEqual(app.alerts.count, 0)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Phase 0 launch"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}

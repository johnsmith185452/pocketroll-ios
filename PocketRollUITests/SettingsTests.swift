import XCTest

final class SettingsTests: XCTestCase {
    @MainActor
    func testRelaunchCameraWithoutChangingPreferences() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-library", UUID().uuidString]
        app.launch()
        XCTAssertTrue(app.buttons["camera.settings"].waitForExistence(timeout: 15))
        app.terminate()
        app.launch()
        XCTAssertTrue(app.buttons["camera.settings"].waitForExistence(timeout: 15))
    }

    @MainActor
    func testRelaunchAfterOpeningSettings() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-library", UUID().uuidString]
        app.launch()
        let settings = app.buttons["camera.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        XCTAssertTrue(app.switches["settings.sound"].waitForExistence(timeout: 10))
        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
    }

    @MainActor
    func testRelaunchAfterChangingPreferencesWithoutScreenshot() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-library", UUID().uuidString]
        app.launch()
        let settings = app.buttons["camera.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        let sound = app.switches["settings.sound"]
        XCTAssertTrue(sound.waitForExistence(timeout: 10))
        sound.tap()
        app.switches["settings.haptics"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
    }

    @MainActor
    func testRelaunchAfterSettingsScreenshotWithoutChanges() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-library", UUID().uuidString]
        app.launch()
        let settings = app.buttons["camera.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        XCTAssertTrue(app.switches["settings.sound"].waitForExistence(timeout: 10))
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
    }

    @MainActor
    func testRelaunchAfterEnablingSoundAndScreenshot() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-library", UUID().uuidString]
        app.launch()
        let settings = app.buttons["camera.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        let sound = app.switches["settings.sound"]
        XCTAssertTrue(sound.waitForExistence(timeout: 10))
        sound.tap()
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
    }

    @MainActor
    func testPreferencesPersistAcrossRelaunchAndCloseReturnsToCamera() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera", "--ui-test-library", UUID().uuidString]
        app.launch()
        let settings = app.buttons["camera.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        let sound = app.switches["settings.sound"]
        XCTAssertTrue(sound.waitForExistence(timeout: 10))
        XCTAssertEqual(sound.value as? String, "0")
        sound.tap()
        let haptics = app.switches["settings.haptics"]
        haptics.tap()
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Preferences and privacy"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        app.terminate()
        app.launch()
        XCTAssertTrue(settings.waitForExistence(timeout: 15))
        settings.tap()
        XCTAssertTrue(sound.waitForExistence(timeout: 10))
        XCTAssertEqual(sound.value as? String, "1")
        XCTAssertEqual(haptics.value as? String, "0")
        app.buttons["settings.close"].tap()
        let shutter = app.buttons["camera.shutter"]
        let resumed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [resumed], timeout: 15), .completed)
        XCTAssertEqual(app.alerts.count, 0)
    }
}

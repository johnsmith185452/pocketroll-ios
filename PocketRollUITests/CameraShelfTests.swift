import XCTest

final class CameraShelfTests: XCTestCase {
    @MainActor
    func testFreePocket01CanBeSelectedAndCameraResumes() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-camera"]
        app.launch()
        let shelf = app.buttons["camera.shelf"]
        XCTAssertTrue(shelf.waitForExistence(timeout: 15))
        shelf.tap()
        let use = app.buttons["shelf.use.pocket-01"]
        XCTAssertTrue(use.waitForExistence(timeout: 10))
        for _ in 0..<4 {
            if app.frame.insetBy(dx: 0, dy: 44).contains(use.frame) { break }
            app.swipeUp()
        }
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Pocket 01 Camera Shelf"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        use.tap()
        let shutter = app.buttons["camera.shutter"]
        let resumed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND hittable == true"), object: shutter)
        XCTAssertEqual(XCTWaiter.wait(for: [resumed], timeout: 15), .completed)
    }
}

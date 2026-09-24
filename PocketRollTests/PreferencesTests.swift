import Foundation
import XCTest
@testable import PocketRoll

@MainActor
final class PreferencesTests: XCTestCase {
    func testPreferencesPersistAndDevelopmentReadsAndUpdatesTheSamePreference() throws {
        let name = "PreferenceTest-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let first = AppPreferences(defaults: defaults)
        XCTAssertTrue(first.hapticsEnabled)
        XCTAssertFalse(first.soundEnabled)
        first.hapticsEnabled = false
        first.soundEnabled = true
        first.shakeEnabled = false
        let reloaded = AppPreferences(defaults: defaults)
        XCTAssertFalse(reloaded.hapticsEnabled)
        XCTAssertTrue(reloaded.soundEnabled)
        XCTAssertFalse(reloaded.shakeEnabled)
        let development = DevelopmentController(preferences: reloaded)
        XCTAssertFalse(development.shakeEnabled)
        development.shakeEnabled = true
        XCTAssertTrue(AppPreferences(defaults: defaults).shakeEnabled)
        reloaded.shakeEnabled = false
        development.begin(active: false) {}
        XCTAssertFalse(development.shakeEnabled)
        development.pause()
    }
}

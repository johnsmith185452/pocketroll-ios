import XCTest
@testable import PocketRoll

final class AppLinksTests: XCTestCase {
    func testConfiguredLinksPreserveThePublishedPagePath() {
        let links = AppLinks(privacyPolicy: "https://developer.apple.com/privacy/", support: "https://support.apple.com/en-us")
        XCTAssertEqual(links.privacyPolicy?.absoluteString, "https://developer.apple.com/privacy/")
        XCTAssertEqual(links.support?.path, "/en-us")
    }

    func testMissingUnsafeAndPlaceholderLinksAreUnavailable() {
        let invalid: [String?] = [nil, "", "$(POCKETROLL_SUPPORT_URL)", "http://support.apple.com", "mailto:a@apple.com",
                                  "file:///private/test", "https://example.com/privacy", "https://docs.example.org/",
                                  "https://localhost/", "https://127.0.0.1/", "https://[::1]/", "https://app.local/",
                                  "https://user:password@support.apple.com", "https://support.apple.com:8443/",
                                  "https://support.apple.com/with space"]
        for value in invalid {
            let links = AppLinks(privacyPolicy: value, support: value)
            XCTAssertNil(links.privacyPolicy, "Must not expose unusable configuration: \(String(describing: value))")
            XCTAssertNil(links.support)
        }
    }
}

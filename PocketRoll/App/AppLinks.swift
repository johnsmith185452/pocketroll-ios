import Foundation

struct AppLinks: Sendable {
    let privacyPolicy: URL?
    let support: URL?

    static var configured: Self {
        Self(privacyPolicy: Bundle.main.object(forInfoDictionaryKey: "PocketRollPrivacyPolicyURL") as? String,
             support: Bundle.main.object(forInfoDictionaryKey: "PocketRollSupportURL") as? String)
    }

    init(privacyPolicy: String?, support: String?) {
        self.privacyPolicy = Self.publicHTTPS(privacyPolicy)
        self.support = Self.publicHTTPS(support)
    }

    private static func publicHTTPS(_ value: String?) -> URL? {
        guard let value, !value.isEmpty,
              value.rangeOfCharacter(from: .whitespacesAndNewlines) == nil,
              let components = URLComponents(string: value), components.scheme?.lowercased() == "https",
              let rawHost = components.host, components.user == nil, components.password == nil,
              components.port == nil || components.port == 443 else { return nil }
        let host = rawHost.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard host.contains("."), !host.contains(":"),
              host.rangeOfCharacter(from: .letters) != nil else { return nil }
        let reserved = ["example.com", "example.org", "example.net", "localhost", "test", "invalid", "local"]
        guard !reserved.contains(where: { host == $0 || host.hasSuffix("." + $0) }) else { return nil }
        return components.url
    }
}

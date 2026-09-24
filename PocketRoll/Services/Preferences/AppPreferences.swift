import Foundation
import Observation

@MainActor
@Observable
final class AppPreferences {
    var hapticsEnabled: Bool { didSet { defaults.set(hapticsEnabled, forKey: "hapticsEnabled") } }
    var soundEnabled: Bool { didSet { defaults.set(soundEnabled, forKey: "soundEnabled") } }
    var shakeEnabled: Bool { didSet { defaults.set(shakeEnabled, forKey: "shakeEnabled") } }
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["hapticsEnabled": true, "soundEnabled": false, "shakeEnabled": true])
        hapticsEnabled = defaults.bool(forKey: "hapticsEnabled")
        soundEnabled = defaults.bool(forKey: "soundEnabled")
        shakeEnabled = defaults.bool(forKey: "shakeEnabled")
    }
}

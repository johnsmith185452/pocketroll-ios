import Foundation

@MainActor
protocol CaptureFeedbackProviding: AnyObject {
    func prepare()
    func shutter()
    func suspend()
}

@MainActor
final class CaptureFeedbackService: CaptureFeedbackProviding {
    let haptics = HapticService()
    let sound = ShutterSoundService()
    private let preferences: AppPreferences

    init(preferences: AppPreferences? = nil) { self.preferences = preferences ?? AppPreferences() }

    func prepare() {
        if preferences.hapticsEnabled { haptics.prepare() }
        sound.isEnabled = preferences.soundEnabled
        sound.prepare()
    }

    func shutter() {
        if preferences.hapticsEnabled { haptics.shutter() }
        sound.isEnabled = preferences.soundEnabled
        sound.shutter()
    }

    func suspend() {
        haptics.suspend()
        sound.suspend()
    }
}

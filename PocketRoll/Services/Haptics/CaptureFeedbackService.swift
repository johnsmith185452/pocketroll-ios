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

    func prepare() {
        haptics.prepare()
        sound.prepare()
    }

    func shutter() {
        haptics.shutter()
        sound.shutter()
    }

    func suspend() {
        haptics.suspend()
        sound.suspend()
    }
}

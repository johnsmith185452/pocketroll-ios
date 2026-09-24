import AVFAudio
import OSLog

@MainActor
final class ShutterSoundService {
    // The system camera sound remains intact. Custom sound is opt-in until device tuning.
    var isEnabled = false
    private var player: AVAudioPlayer?
    private let logger = Logger(subsystem: "com.endriartono.pocketroll", category: "ShutterSound")

    func prepare() {
        guard isEnabled, player == nil else { return }
        logger.notice("[DEBUG-CM-AUDIO] sound prepare entered")
        guard let url = Bundle.main.url(forResource: "pocket-shutter", withExtension: "wav") else {
            logger.error("Shutter sound resource is missing.")
            return
        }
        do {
            // Ambient already mixes with other audio and respects the Silent switch.
            logger.notice("[DEBUG-CM-AUDIO] before setCategory")
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            logger.notice("[DEBUG-CM-AUDIO] after setCategory")
            let player = try AVAudioPlayer(contentsOf: url)
            logger.notice("[DEBUG-CM-AUDIO] after player init")
            player.volume = 0.25
            logger.notice("[DEBUG-CM-AUDIO] before prepareToPlay")
            player.prepareToPlay()
            logger.notice("[DEBUG-CM-AUDIO] after prepareToPlay")
            self.player = player
        } catch { logger.notice("Optional shutter sound is unavailable.") }
    }

    func shutter() {
        guard isEnabled else { return }
        prepare()
        player?.currentTime = 0
        if player?.play() == false { logger.notice("Optional shutter sound could not play.") }
    }

    func suspend() { player?.stop() }
}

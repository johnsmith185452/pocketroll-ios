import AVFAudio
import Foundation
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
        trace("sound prepare entered")
        guard let url = Bundle.main.url(forResource: "pocket-shutter", withExtension: "wav") else {
            logger.error("Shutter sound resource is missing.")
            return
        }
        do {
            // Ambient already mixes with other audio and respects the Silent switch.
            logger.notice("[DEBUG-CM-AUDIO] before setCategory")
            trace("before setCategory")
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            logger.notice("[DEBUG-CM-AUDIO] after setCategory")
            trace("after setCategory")
            let player = try AVAudioPlayer(contentsOf: url)
            logger.notice("[DEBUG-CM-AUDIO] after player init")
            trace("after player init")
            player.volume = 0.25
            // Diagnostic: isolate audio-hardware acquisition from player construction.
            // AVAudioPlayer.play() will prepare on the first shutter if needed.
            logger.notice("[DEBUG-CM-AUDIO] prepareToPlay deferred")
            trace("prepareToPlay deferred")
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

    private func trace(_ stage: String) {
        #if DEBUG && targetEnvironment(simulator)
        let destination = URL.cachesDirectory.appending(path: "AudioTrace.txt")
        let line = "\(Date().timeIntervalSince1970) [DEBUG-CM-AUDIO] \(stage)\n"
        if !FileManager.default.fileExists(atPath: destination.path) {
            _ = FileManager.default.createFile(atPath: destination.path, contents: Data())
        }
        if let handle = try? FileHandle(forWritingTo: destination) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: Data(line.utf8))
        }
        #endif
    }
}

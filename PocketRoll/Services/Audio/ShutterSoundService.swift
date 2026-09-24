import AVFAudio
import Foundation
import OSLog

@MainActor
final class ShutterSoundService {
    // The system camera sound remains intact. Custom sound is opt-in until device tuning.
    var isEnabled = false
    private let audio = ShutterAudioWorker()
    private var pending: Task<Void, Never>?

    func prepare() {
        guard isEnabled else { return }
        enqueue { await $0.prepare() }
    }

    func shutter() {
        guard isEnabled else { return }
        let issuedAt = ProcessInfo.processInfo.systemUptime
        enqueue { await $0.shutter(issuedAt: issuedAt) }
    }

    func suspend() { enqueue { await $0.suspend() } }

    private func enqueue(_ operation: @escaping @Sendable (ShutterAudioWorker) async -> Void) {
        let previous = pending
        let audio = audio
        pending = Task {
            await previous?.value
            await operation(audio)
        }
    }
}

private actor ShutterAudioWorker {
    private var player: AVAudioPlayer?
    private var prepared = false
    private let logger = Logger(subsystem: "com.endriartono.pocketroll", category: "ShutterSound")

    func prepare() {
        if player == nil {
            guard let url = Bundle.main.url(forResource: "pocket-shutter", withExtension: "wav") else {
                logger.error("Shutter sound resource is missing.")
                return
            }
            do {
                // Ambient mixes with other audio and respects the Silent switch.
                try AVAudioSession.sharedInstance().setCategory(.ambient)
                let player = try AVAudioPlayer(contentsOf: url)
                player.volume = 0.25
                self.player = player
            } catch {
                logger.notice("Optional shutter sound is unavailable.")
                return
            }
        }
        guard !prepared else { return }
        prepared = player?.prepareToPlay() ?? false
    }

    func shutter(issuedAt: TimeInterval) {
        prepare()
        // An unavailable audio route must never play a noticeably late shutter sound.
        guard ProcessInfo.processInfo.systemUptime - issuedAt < 0.35 else { return }
        player?.currentTime = 0
        if player?.play() == false { logger.notice("Optional shutter sound could not play.") }
    }

    func suspend() {
        player?.stop()
        prepared = false
    }
}

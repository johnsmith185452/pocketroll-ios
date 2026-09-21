import CoreHaptics
import OSLog
import UIKit

@MainActor
final class HapticService {
    var isEnabled = true
    private enum State: Equatable { case stopped, starting(UUID), ready, unsupported }
    private var state: State = .stopped
    private var engine: CHHapticEngine?
    private var wantsPlayback = false
    private let fallback = UIImpactFeedbackGenerator(style: .rigid)
    private let logger = Logger(subsystem: "com.endriartono.pocketroll", category: "Haptics")

    func prepare() {
        guard isEnabled else { return }
        wantsPlayback = true
        fallback.prepare()
        guard state == .stopped else { return }
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
            state = .unsupported
            return
        }
        do {
            if engine == nil {
                let engine = try CHHapticEngine()
                engine.playsHapticsOnly = true
                engine.isAutoShutdownEnabled = true
                engine.stoppedHandler = { [weak self] _ in
                    Task { @MainActor in self?.state = .stopped }
                }
                engine.resetHandler = { [weak self] in
                    Task { @MainActor in
                        guard let self else { return }
                        self.state = .stopped
                        if self.wantsPlayback { self.prepare() }
                    }
                }
                self.engine = engine
            }
            let request = UUID()
            state = .starting(request)
            engine?.start { [weak self] error in
                let succeeded = error == nil
                Task { @MainActor in
                    guard let self, self.state == .starting(request) else { return }
                    self.state = succeeded ? .ready : .stopped
                }
            }
        } catch {
            state = .stopped
            logger.notice("Custom haptics unavailable; using system feedback.")
        }
    }

    func shutter() {
        guard isEnabled else { return }
        prepare()
        guard state == .ready, let engine else {
            fallback.impactOccurred(intensity: 0.55)
            return
        }
        do {
            let strike = CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.68),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.7)
            ], relativeTime: 0)
            let returnStop = CHHapticEvent(eventType: .hapticTransient, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.2),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3)
            ], relativeTime: 0.024)
            let pattern = try CHHapticPattern(events: [strike, returnStop], parameters: [])
            let player = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            state = .stopped
            fallback.impactOccurred(intensity: 0.55)
            logger.notice("Haptic playback fell back to system feedback.")
        }
    }

    func suspend() {
        wantsPlayback = false
        state = .stopped
        engine?.stop(completionHandler: nil)
    }
}

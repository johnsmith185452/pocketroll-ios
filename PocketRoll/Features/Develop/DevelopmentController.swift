import Foundation
import Observation

@MainActor
@Observable
final class DevelopmentController {
    private(set) var progress = DevelopmentProgress()
    private(set) var isHolding = false
    private(set) var isRunning = false
    var shakeEnabled = true {
        didSet {
            preferences?.shakeEnabled = shakeEnabled
            guard isRunning else { return }
            if shakeEnabled { motion.start() } else { motion.stop() }
            detector = ShakeDetector()
        }
    }

    @ObservationIgnored private let motion: any DevelopmentMotionReading
    @ObservationIgnored private let preferences: AppPreferences?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var detector = ShakeDetector()
    @ObservationIgnored private var completion: (@MainActor () -> Void)?

    init(motion: (any DevelopmentMotionReading)? = nil, preferences: AppPreferences? = nil) {
        self.motion = motion ?? DevelopmentMotionService()
        self.preferences = preferences
        shakeEnabled = preferences?.shakeEnabled ?? true
    }

    deinit { ticker?.cancel() }

    func begin(active: Bool, completion: @escaping @MainActor () -> Void) {
        pause()
        if let preferences { shakeEnabled = preferences.shakeEnabled }
        progress = DevelopmentProgress()
        detector = ShakeDetector()
        self.completion = completion
        if active { resume() }
    }

    func resume() {
        guard !isRunning, !progress.isComplete, completion != nil else { return }
        isRunning = true
        if shakeEnabled { motion.start() }
        ticker = Task { [weak self] in
            let clock = ContinuousClock()
            var previous = clock.now
            while !Task.isCancelled {
                do { try await clock.sleep(for: .milliseconds(50), tolerance: .milliseconds(10)) }
                catch { return }
                guard !Task.isCancelled else { return }
                let now = clock.now
                let elapsed = previous.duration(to: now).components
                previous = now
                self?.advance(seconds: Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18)
            }
        }
    }

    func pause() {
        isRunning = false
        isHolding = false
        ticker?.cancel()
        ticker = nil
        motion.stop()
        detector = ShakeDetector()
    }

    func setHolding(_ holding: Bool) {
        isHolding = isRunning && holding
    }

    func boost() {
        guard isRunning else { return }
        progress.boost()
        finishIfReady()
    }

    func advance(seconds: Double) {
        guard isRunning else { return }
        progress.advance(seconds: seconds, holding: isHolding)
        if shakeEnabled, detector.sample(acceleration: motion.acceleration, seconds: seconds) {
            progress.shake()
        }
        finishIfReady()
    }

    private func finishIfReady() {
        guard progress.isComplete else { return }
        let finished = completion
        completion = nil
        pause()
        finished?()
    }
}

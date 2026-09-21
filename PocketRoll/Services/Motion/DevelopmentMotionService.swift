import CoreMotion
import Foundation

@MainActor
protocol DevelopmentMotionReading: AnyObject {
    func start()
    func stop()
    var acceleration: Double? { get }
}

@MainActor
final class DevelopmentMotionService: DevelopmentMotionReading {
    private let manager = CMMotionManager()

    func start() {
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 20.0
        // Poll the latest fused sample with the development tick; no callback backlog.
        manager.startDeviceMotionUpdates()
    }

    func stop() { manager.stopDeviceMotionUpdates() }

    var acceleration: Double? {
        guard manager.isDeviceMotionActive, let sample = manager.deviceMotion?.userAcceleration else { return nil }
        let magnitude = sqrt(sample.x * sample.x + sample.y * sample.y + sample.z * sample.z)
        return magnitude.isFinite ? magnitude : nil
    }
}

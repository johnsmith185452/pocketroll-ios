import Foundation

struct DevelopmentProgress: Equatable {
    private(set) var value = 0.0
    var isComplete: Bool { value >= 1 }

    mutating func advance(seconds: Double, holding: Bool) {
        guard seconds.isFinite, seconds > 0 else { return }
        // A resting print develops in twelve active seconds; holding warms it faster.
        add(seconds * (holding ? 3 : 1) / 12)
    }

    mutating func boost() { add(0.08) }
    mutating func shake() { add(0.025) }

    private mutating func add(_ amount: Double) {
        value = min(1, max(0, value + amount))
    }
}

struct ShakeDetector {
    private var armed = true
    private var cooldown = 0.0

    mutating func sample(acceleration: Double?, seconds: Double) -> Bool {
        guard seconds.isFinite, seconds >= 0 else { return false }
        cooldown = max(0, cooldown - seconds)
        guard let acceleration, acceleration.isFinite, acceleration >= 0 else { return false }
        if acceleration < 0.25 { armed = true }
        guard armed, cooldown == 0, acceleration > 0.9 else { return false }
        armed = false
        cooldown = 0.3
        return true
    }
}

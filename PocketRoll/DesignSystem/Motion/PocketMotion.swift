import SwiftUI

enum PocketMotion {
    // Short travel into the shutter's mechanical stop; not an ornamental bounce.
    static let shutterCompression = Animation.easeOut(duration: 0.12)
}

@propertyWrapper
@MainActor
struct PocketReduceMotion: DynamicProperty {
    @Environment(\.accessibilityReduceMotion) private var systemValue

    var wrappedValue: Bool {
        #if DEBUG && targetEnvironment(simulator)
        let fixtureValue = SimulatorCaptureFixture.reduceMotion
        return systemValue || fixtureValue
        #else
        return systemValue
        #endif
    }
}

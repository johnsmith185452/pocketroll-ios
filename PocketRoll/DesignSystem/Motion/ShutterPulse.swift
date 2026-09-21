import SwiftUI

struct ShutterPulse: View {
    let sequence: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Color.black
            .keyframeAnimator(initialValue: 0.0, trigger: sequence) { content, opacity in
                content.opacity(reduceMotion ? 0 : opacity)
            } keyframes: { _ in
                LinearKeyframe(0.5, duration: 0.018)
                LinearKeyframe(0, duration: 0.07)
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

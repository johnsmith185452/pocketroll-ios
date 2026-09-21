import SwiftUI

struct ShutterPulse: View {
    let sequence: Int
    @PocketReduceMotion private var reduceMotion

    var body: some View {
        Color.black
            .keyframeAnimator(initialValue: 0.0, trigger: sequence) { content, opacity in
                content.opacity(opacity)
            } keyframes: { _ in
                LinearKeyframe(0.5, duration: 0.018)
                LinearKeyframe(0, duration: 0.07)
            }
            .opacity(reduceMotion ? 0 : 1)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

import SwiftUI

struct DevelopmentControls: View {
    let model: DevelopmentController

    var body: some View {
        VStack(spacing: 12) {
            ProgressView(value: model.progress.value)
                .tint(PocketTheme.accent)
                .accessibilityLabel("Print development")
                .accessibilityValue("\(Int(model.progress.value * 100)) percent")
                .accessibilityIdentifier("develop.progress")

            Button(action: model.boost) {
                Text(model.isHolding ? "Warming the print" : "Hold to develop")
                    .font(.system(.callout, design: .monospaced, weight: .medium))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                    .frame(minHeight: 44)
                    .foregroundStyle(PocketTheme.graphite)
                    .background(PocketTheme.paper)
            }
            .buttonStyle(DevelopmentHoldStyle(pressing: model.setHolding))
            .accessibilityLabel("Develop faster")
            .accessibilityHint("Hold to warm the print, or activate for a small boost. Waiting also works.")
            .accessibilityIdentifier("develop.hold")

            Text(model.shakeEnabled ? "Or wait. A gentle shake also helps." : "Or simply wait for your print.")
                .font(.footnote)
                .foregroundStyle(PocketTheme.secondary)
                .multilineTextAlignment(.center)

            Toggle("Shake to develop", isOn: Binding(get: { model.shakeEnabled }, set: { model.shakeEnabled = $0 }))
                .font(.footnote)
                .tint(PocketTheme.accent)
                .frame(minHeight: 44)
                .accessibilityIdentifier("develop.shake")
        }
    }
}

private struct DevelopmentHoldStyle: ButtonStyle {
    let pressing: (Bool) -> Void

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.08 : 0)
            .onChange(of: configuration.isPressed) { _, value in pressing(value) }
            .onDisappear { pressing(false) }
    }
}

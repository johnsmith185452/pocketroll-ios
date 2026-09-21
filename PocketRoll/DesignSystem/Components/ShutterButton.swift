import SwiftUI

struct ShutterButton: View {
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(PocketTheme.paper)
                .padding(9)
                .overlay {
                    Circle().strokeBorder(PocketTheme.paper.opacity(0.65), lineWidth: 1)
                }
                .frame(width: 82, height: 82)
                .contentShape(Circle())
        }
        .buttonStyle(MechanicalShutterStyle())
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityLabel("Take photo")
        .accessibilityHint(isEnabled ? "Capture a new photo" : "Camera is not ready")
        .accessibilityIdentifier("camera.shutter")
    }
}

private struct MechanicalShutterStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .brightness(configuration.isPressed ? -0.1 : 0)
            .animation(reduceMotion ? nil : PocketMotion.shutterCompression, value: configuration.isPressed)
    }
}

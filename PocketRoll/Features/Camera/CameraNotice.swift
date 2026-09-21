import SwiftUI

struct CameraNotice: View {
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.aperture")
                .font(.system(size: 32, weight: .ultraLight))
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .accessibilityIdentifier("camera.notice")
            Text(message)
                .font(.callout)
                .foregroundStyle(PocketTheme.secondary)
            if let actionTitle, let action {
                InstrumentButton(title: actionTitle, action: action)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .multilineTextAlignment(.center)
        .foregroundStyle(PocketTheme.paper)
    }
}

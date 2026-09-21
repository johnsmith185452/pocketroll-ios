import SwiftUI

struct AppRootView: View {
    var body: some View {
        ZStack {
            Color(red: 0.065, green: 0.070, blue: 0.074)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 24) {
                Text("POCKETROLL")
                    .font(.system(.caption, design: .monospaced))
                    .tracking(4)
                    .accessibilityIdentifier("app.brand")

                Spacer()

                Text("POCKET 01")
                    .font(.system(.largeTitle, design: .monospaced, weight: .medium))
                    .accessibilityAddTraits(.isHeader)

                Text("A tiny camera.\nA slower moment.")
                    .font(.title2)
                    .fixedSize(horizontal: false, vertical: true)

                Rectangle()
                    .fill(.white.opacity(0.2))
                    .frame(height: 1)
                    .accessibilityHidden(true)

                Text("Camera experience in development.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("app.foundationStatus")

                Spacer()
            }
            .padding(32)
            .foregroundStyle(Color(red: 0.94, green: 0.92, blue: 0.86))
        }
    }
}

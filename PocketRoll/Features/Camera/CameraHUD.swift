import SwiftUI

struct CameraHUD: View {
    var body: some View {
        HStack(alignment: .top, spacing: PocketTheme.Space.regular) {
            VStack(alignment: .leading, spacing: 6) {
                TechnicalLabel("POCKETROLL", color: PocketTheme.paper)
                    .accessibilityIdentifier("app.brand")
                Text("POCKET 01")
                    .font(.system(.title2, design: .monospaced, weight: .medium))
                    .foregroundStyle(PocketTheme.paper)
                    .accessibilityAddTraits(.isHeader)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 6) {
                TechnicalLabel("COLOR NEGATIVE")
                Text("P400")
                    .font(.system(.title3, design: .monospaced, weight: .medium))
                    .foregroundStyle(PocketTheme.accent)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Film: P400 color negative")
        }
    }
}

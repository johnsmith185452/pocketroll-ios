import SwiftUI

struct CameraHUD: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: PocketTheme.Space.regular))
            : AnyLayout(HStackLayout(alignment: .top, spacing: PocketTheme.Space.regular))

        layout {
            VStack(alignment: .leading, spacing: 6) {
                TechnicalLabel("POCKETROLL", color: PocketTheme.paper)
                    .accessibilityIdentifier("app.brand")
                Text("POCKET 01")
                    .font(.system(.title2, design: .monospaced, weight: .medium))
                    .foregroundStyle(PocketTheme.paper)
                    .accessibilityAddTraits(.isHeader)
            }

            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 4)
            }

            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 6) {
                TechnicalLabel(dynamicTypeSize.isAccessibilitySize ? "FILM" : "COLOR NEGATIVE")
                Text("P400")
                    .font(.system(.title3, design: .monospaced, weight: .medium))
                    .foregroundStyle(PocketTheme.accent)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Film: P400 color negative")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

import SwiftUI

struct CameraHUD: View {
    var stock: FilmStock = .p400
    var camera: CameraDefinition = .pocket01
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: PocketTheme.Space.regular))
            : AnyLayout(HStackLayout(alignment: .top, spacing: PocketTheme.Space.regular))

        layout {
            VStack(alignment: .leading, spacing: 6) {
                TechnicalLabel("POCKETROLL", color: PocketTheme.paper)
                    .accessibilityIdentifier("app.brand")
                Text(camera.name)
                    .font(.system(.title2, design: .monospaced, weight: .medium))
                    .foregroundStyle(PocketTheme.paper)
                    .accessibilityAddTraits(.isHeader)
            }

            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 4)
            }

            VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: 6) {
                TechnicalLabel(dynamicTypeSize.isAccessibilitySize ? "FILM" : stock.category)
                Text(stock.rawValue)
                    .font(.system(.title3, design: .monospaced, weight: .medium))
                    .foregroundStyle(PocketTheme.accent)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Film: \(stock.rawValue), \(stock.category.lowercased())")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

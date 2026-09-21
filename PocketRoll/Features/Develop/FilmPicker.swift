import SwiftUI

struct FilmPicker: View {
    let selection: FilmStock
    let select: (FilmStock) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TechnicalLabel("FILM STOCK")
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                ForEach(FilmStock.allCases) { stock in
                    Button { select(stock) } label: {
                        Text(stock.rawValue)
                            .font(.system(.callout, design: .monospaced, weight: .medium))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(selection == stock ? PocketTheme.graphite : PocketTheme.paper)
                            .background(selection == stock ? PocketTheme.paper : .clear)
                            .overlay { Rectangle().strokeBorder(PocketTheme.hairline, lineWidth: 1) }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(stock.rawValue). \(stock.character)")
                    .accessibilityAddTraits(selection == stock ? .isSelected : [])
                    .accessibilityIdentifier("film.\(stock.rawValue)")
                }
            }
            Text(selection.character)
                .font(.footnote)
                .foregroundStyle(PocketTheme.secondary)
        }
    }
}

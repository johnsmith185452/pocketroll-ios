import SwiftUI

struct TechnicalLabel: View {
    let text: String
    var color: Color = PocketTheme.secondary

    init(_ text: String, color: Color = PocketTheme.secondary) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(.system(.caption2, design: .monospaced, weight: .medium))
            .tracking(1.5)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }
}

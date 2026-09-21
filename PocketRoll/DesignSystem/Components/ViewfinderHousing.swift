import SwiftUI

struct ViewfinderHousing<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            Color.black
            content()
        }
        .clipShape(RoundedRectangle(cornerRadius: 4))
        .overlay {
            RoundedRectangle(cornerRadius: 4)
                .strokeBorder(PocketTheme.hairline, lineWidth: 1)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .topLeading) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .ultraLight))
                .foregroundStyle(PocketTheme.paper.opacity(0.6))
                .padding(14)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "plus")
                .font(.system(size: 11, weight: .ultraLight))
                .foregroundStyle(PocketTheme.paper.opacity(0.6))
                .padding(14)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
    }
}

import SwiftUI

struct PhotoPaperView: View {
    let photo: CapturedPhoto
    let developmentProgress: Double
    let stock: FilmStock

    private var progress: Double { developmentProgress.isFinite ? min(max(developmentProgress, 0), 1) : 0 }

    var body: some View {
        VStack(spacing: 0) {
            CapturedPhotoView(photo: photo, stock: stock)
                .aspectRatio(3.0 / 4.0, contentMode: .fit)
                .background(PocketTheme.housing)
                .saturation(progress)
                .contrast(0.04 + 0.96 * progress * progress)
                .brightness(0.5 * (1 - progress))
                .blur(radius: 8 * pow(1 - progress, 2))
                .overlay(PocketTheme.paper.opacity(0.45 * (1 - progress)))
                .clipped()
                .accessibilityHidden(progress < 1)
            Text("POCKETROLL / \(stock.rawValue)")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .tracking(2)
                .foregroundStyle(PocketTheme.graphite)
                .frame(height: 32)
                .accessibilityHidden(true)
        }
        .padding(12)
        .background(PocketTheme.paper)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(progress < 1 ? "Undeveloped print" : "Revealed print")
        .accessibilityIdentifier("photo.print")
    }
}

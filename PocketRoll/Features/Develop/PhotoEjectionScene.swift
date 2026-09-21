import SwiftUI

struct PhotoEjectionScene: View {
    let photo: CapturedPhoto
    let isEjecting: Bool
    let developmentProgress: Double
    let stock: FilmStock
    let finished: @MainActor (UUID) -> Void
    @PocketReduceMotion private var reduceMotion
    @State private var hasEjected = false

    var body: some View {
        GeometryReader { geometry in
            let width = max(80, min(geometry.size.width - 40, (geometry.size.height - 60) * 0.75))
            ZStack(alignment: .bottom) {
                PhotoPaperView(photo: photo, developmentProgress: developmentProgress, stock: stock)
                    .frame(width: width)
                    .rotationEffect(.degrees(hasEjected || reduceMotion ? -1 : 0))
                    .offset(y: hasEjected || reduceMotion ? 0 : geometry.size.height * 0.9)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                Rectangle()
                    .fill(PocketTheme.housing)
                    .frame(height: 16)
                    .overlay(alignment: .top) {
                        Rectangle().fill(PocketTheme.hairline).frame(height: 1)
                    }
                    .accessibilityHidden(true)
            }
            .clipped()
        }
        .task(id: photo.id) {
            guard isEjecting else {
                hasEjected = true
                return
            }
            hasEjected = false
            if reduceMotion {
                hasEjected = true
            } else {
                withAnimation(.interpolatingSpring(mass: 1.25, stiffness: 170, damping: 26, initialVelocity: 0)) {
                    hasEjected = true
                }
                do { try await Task.sleep(for: .milliseconds(950)) }
                catch { return }
            }
            guard !Task.isCancelled else { return }
            finished(photo.id)
        }
    }
}

import SwiftUI

struct CameraScreen: View {
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: PocketTheme.Space.section) {
                    CameraHUD()

                    ViewfinderHousing {
                        VStack(spacing: 12) {
                            Image(systemName: "camera.aperture")
                                .font(.system(size: 32, weight: .ultraLight))
                            Text("A slower moment.")
                                .font(.callout)
                            Text("Camera connection comes next.")
                                .font(.footnote)
                                .foregroundStyle(PocketTheme.secondary)
                                .accessibilityIdentifier("app.foundationStatus")
                        }
                        .multilineTextAlignment(.center)
                        .padding(24)
                        .foregroundStyle(PocketTheme.paper)
                    }
                    .frame(height: previewHeight(in: geometry.size))
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel("Viewfinder")

                    HStack {
                        TechnicalLabel("01 / DIGITAL INSTRUMENT")
                            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                            .accessibilityHidden(true)
                        Spacer()
                        TechnicalLabel("1×", color: PocketTheme.paper)
                    }

                    HStack(spacing: 32) {
                        secondaryControl("Rolls", symbol: "rectangle.stack")
                        Spacer(minLength: 0)
                        ShutterButton(isEnabled: false, action: {})
                        Spacer(minLength: 0)
                        secondaryControl("Settings", symbol: "slider.horizontal.3")
                    }

                    Rectangle()
                        .fill(PocketTheme.hairline)
                        .frame(height: 1)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, PocketTheme.Space.outer)
                .padding(.vertical, PocketTheme.Space.regular)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .clipped()
            .accessibilityIdentifier("camera.scroll")
        }
    }

    private func previewHeight(in size: CGSize) -> CGFloat {
        // Preserve the preview's priority while letting larger text scroll naturally.
        min(max(size.height - 270, 220), max(size.width - 56, 0) * 4 / 3)
    }

    private func secondaryControl(_ title: String, symbol: String) -> some View {
        Button {} label: {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .light))
                .frame(width: PocketTheme.minimumTouchTarget, height: PocketTheme.minimumTouchTarget)
        }
        .foregroundStyle(PocketTheme.secondary)
        .disabled(true)
        .accessibilityLabel(title)
        .accessibilityHint("Available in a later development phase")
    }
}

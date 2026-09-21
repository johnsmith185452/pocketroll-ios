import SwiftUI

struct InstrumentButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(.callout, design: .monospaced, weight: .medium))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 18)
                .frame(minHeight: PocketTheme.minimumTouchTarget)
                .foregroundStyle(PocketTheme.graphite)
                .background(PocketTheme.paper)
        }
        .buttonStyle(.plain)
    }
}

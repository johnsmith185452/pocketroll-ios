import SwiftUI

struct CameraShelfScreen: View {
    let selected: CameraDefinition
    let select: (CameraDefinition.ID) -> Bool
    @Environment(\.dismiss) private var dismiss
    @State private var selectionError = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    TechnicalLabel("POCKETROLL / INSTRUMENTS")
                    Text("Camera Shelf").font(.system(.largeTitle, design: .monospaced).weight(.medium))
                    ForEach(CameraDefinition.available) { camera in
                        VStack(alignment: .leading, spacing: 24) {
                            PocketCameraDrawing().aspectRatio(1.6, contentMode: .fit)
                            HStack(alignment: .firstTextBaseline) {
                                Text(camera.name).font(.system(.title2, design: .monospaced))
                                Spacer(minLength: 12)
                                TechnicalLabel(selected.id == camera.id ? "LOADED" : "AVAILABLE", color: PocketTheme.accent)
                            }
                            Text(camera.character).font(.title3)
                            Rectangle().fill(PocketTheme.hairline).frame(height: 1)
                            VStack(alignment: .leading, spacing: 12) {
                                TechnicalLabel("WIDE LENS / DIGITAL ZOOM")
                                Text(camera.stocks.map(\.rawValue).joined(separator: "  /  "))
                                    .font(.system(.body, design: .monospaced))
                                Text("Capture. Eject. Develop. Keep.")
                                    .foregroundStyle(PocketTheme.secondary)
                                Text("Camera and three films included.")
                                    .font(.footnote).foregroundStyle(PocketTheme.secondary)
                            }
                            InstrumentButton(title: "Use \(camera.name)") {
                                if select(camera.id) { dismiss() }
                                else { selectionError = true }
                            }
                            .accessibilityIdentifier("shelf.use.\(camera.id)")
                            if selectionError { Text("Finish the current photo before changing cameras.").foregroundStyle(PocketTheme.accent) }
                        }
                    }
                }
                .padding(28)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(PocketTheme.graphite)
            .foregroundStyle(PocketTheme.paper)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }.accessibilityIdentifier("shelf.close")
                }
            }
            .toolbarBackground(PocketTheme.graphite, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .tint(PocketTheme.paper)
        .preferredColorScheme(.dark)
    }
}

// Original vector geometry: a quiet instrument silhouette, not a new hardware claim.
private struct PocketCameraDrawing: View {
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(PocketTheme.housing)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(PocketTheme.hairline, lineWidth: 1))
                Rectangle().fill(PocketTheme.graphite).frame(height: height * 0.08).offset(y: height * 0.32)
                Circle().fill(PocketTheme.graphite).frame(width: height * 0.72)
                    .overlay(Circle().stroke(PocketTheme.paper.opacity(0.5), lineWidth: 1).padding(height * 0.06))
                Circle().stroke(PocketTheme.hairline, lineWidth: 4).frame(width: height * 0.36)
                Circle().fill(PocketTheme.paper.opacity(0.12)).frame(width: height * 0.12)
                RoundedRectangle(cornerRadius: 2).fill(PocketTheme.paper).frame(width: width * 0.12, height: height * 0.13)
                    .offset(x: -width * 0.34, y: -height * 0.28)
                Circle().fill(PocketTheme.accent).frame(width: height * 0.04)
                    .offset(x: width * 0.37, y: -height * 0.30)
                Text("01").font(.system(size: height * 0.08, design: .monospaced)).foregroundStyle(PocketTheme.paper)
                    .offset(x: width * 0.35, y: height * 0.20)
            }
            .padding(8)
        }
        .accessibilityHidden(true)
    }
}

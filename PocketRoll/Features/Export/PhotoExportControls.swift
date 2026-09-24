import SwiftUI

struct PhotoExportControls: View {
    let photoID: UUID
    @Bindable var controller: ExportController
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 20) { actions }
                VStack(alignment: .leading, spacing: 12) { actions }
            }
            .disabled(controller.isOccupied)
            if controller.isBusy { ProgressView("Preparing print").tint(PocketTheme.paper).font(.footnote) }
            if let message = controller.message {
                Text(message).font(.footnote).foregroundStyle(PocketTheme.secondary)
                    .accessibilityIdentifier("export.message")
            }
            if controller.canOpenSettings {
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .frame(minHeight: 44).tint(PocketTheme.accent)
            }
        }
        .sheet(item: $controller.share) { file in
            ActivitySheet(file: file) { errorMessage in
                Task { await controller.finishedSharing(file, errorMessage: errorMessage) }
            }
        }
    }

    @ViewBuilder private var actions: some View {
        Button { Task { await controller.save(photoID) } } label: {
            Label("Save", systemImage: "square.and.arrow.down").frame(minHeight: 44)
        }
        .accessibilityLabel("Save to Photos").accessibilityIdentifier("photo.save")
        Button { Task { await controller.prepareShare(photoID) } } label: {
            Label("Share", systemImage: "square.and.arrow.up").frame(minHeight: 44)
        }
        .accessibilityLabel("Share print").accessibilityIdentifier("photo.share")
    }
}

private struct ActivitySheet: UIViewControllerRepresentable {
    let file: PreparedExport
    let completion: @MainActor (String?) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [file.url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, error in
            let message = error?.localizedDescription
            Task { @MainActor in completion(message) }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

import SwiftUI

struct CapturedPhotoView: View {
    let photo: CapturedPhoto
    @State private var image: UIImage?
    @State private var loadError: String?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .accessibilityLabel("Your captured photo")
            } else if let loadError {
                CameraNotice(title: "Preview unavailable", message: loadError)
            } else {
                ProgressView("Loading photo")
                    .tint(PocketTheme.paper)
            }
        }
        .task(id: photo.id) {
            image = nil
            loadError = nil
            do {
                let thumbnail = try await ThumbnailLoader.shared.load(photo.originalURL)
                try Task.checkCancellation()
                image = UIImage(cgImage: thumbnail)
            } catch is CancellationError {
                return
            } catch {
                loadError = "The original is saved, but its preview could not be opened."
            }
        }
    }
}

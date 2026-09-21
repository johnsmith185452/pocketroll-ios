import SwiftUI

struct CapturedPhotoView: View {
    let photo: CapturedPhoto
    var stock: FilmStock = .p400
    @State private var image: UIImage?
    @State private var loadError: String?
    @State private var retry = 0

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .accessibilityLabel("Your captured photo")
                    .accessibilityIdentifier("photo.preview.\(stock.rawValue)")
            } else if let loadError {
                CameraNotice(title: "Preview unavailable", message: loadError, actionTitle: "Retry") { retry += 1 }
            } else {
                ProgressView("Loading photo")
                    .tint(PocketTheme.paper)
            }
        }
        .task(id: PreviewRequest(photo: photo.id, stock: stock, retry: retry)) {
            image = nil
            loadError = nil
            do {
                let thumbnail = try await FilmEngine.shared.preview(photo, stock: stock)
                try Task.checkCancellation()
                image = UIImage(cgImage: thumbnail)
            } catch is CancellationError {
                return
            } catch {
                loadError = "The original is saved, but its preview could not be opened."
            }
        }
    }

    private struct PreviewRequest: Equatable {
        let photo: UUID
        let stock: FilmStock
        let retry: Int
    }
}

import SwiftUI

struct RollThumbnail: View {
    let photo: LibraryPhoto
    let archive: PhotoArchive
    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                PocketTheme.housing
                if let image {
                    Image(uiImage: image).resizable().scaledToFit()
                } else if failed || photo.isMissing {
                    Image(systemName: "photo.badge.exclamationmark").foregroundStyle(PocketTheme.secondary)
                } else { ProgressView().tint(PocketTheme.paper) }
            }
            .aspectRatio(3.0 / 4.0, contentMode: .fit)
            HStack(spacing: 4) {
                Text(String(format: "%02d", photo.exposure))
                Spacer(minLength: 0)
                if photo.isFavorite { Image(systemName: "star.fill") }
                Text(photo.film.rawValue)
            }
            .font(.system(.caption2, design: .monospaced))
            .foregroundStyle(PocketTheme.graphite)
        }
        .padding(8)
        .background(PocketTheme.paper)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Exposure \(photo.exposure), \(photo.film.rawValue)\(photo.isFavorite ? ", favorite" : "")\(photo.isMissing ? ", original unavailable" : "")")
        .task(id: photo.film) {
            image = nil
            failed = false
            do {
                let thumbnail = try await archive.thumbnail(for: photo.id, stock: photo.film)
                try Task.checkCancellation()
                image = UIImage(cgImage: thumbnail)
            } catch is CancellationError { return }
            catch { failed = true }
        }
    }
}

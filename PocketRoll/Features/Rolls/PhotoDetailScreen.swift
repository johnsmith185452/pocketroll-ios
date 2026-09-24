import SwiftUI

struct PhotoDetailScreen: View {
    let id: UUID
    let library: LibraryController
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false

    private var photo: LibraryPhoto? { library.photos.first { $0.id == id } }

    var body: some View {
        ScrollView {
            if let photo {
                VStack(alignment: .leading, spacing: 24) {
                    TechnicalLabel(String(format: "ROLL %02d / EXPOSURE %02d", photo.roll, photo.exposure))
                    if photo.isMissing {
                        CameraNotice(title: "Original unavailable", message: "The record is kept so a missing file is never silently discarded. Restore your device backup if available, or delete this entry.", actionTitle: "Retry") { Task { await library.reload() } }
                    } else {
                        PhotoPaperView(photo: photo.capture, developmentProgress: 1, stock: photo.film)
                    }
                    Text(photo.capture.createdAt.formatted(date: .abbreviated, time: .shortened))
                        .font(.system(.footnote, design: .monospaced)).foregroundStyle(PocketTheme.secondary)
                    FilmPicker(selection: photo.film) { stock in Task { _ = await library.selectFilm(stock, for: id) } }
                        .disabled(library.isMutating || photo.isMissing)
                    InstrumentButton(title: photo.isFavorite ? "Remove favorite" : "Favorite") { Task { await library.favorite(photo) } }
                        .accessibilityIdentifier("photo.favorite")
                        .accessibilityValue(photo.isFavorite ? "Favorite" : "Not favorite")
                        .disabled(library.isMutating)
                    if let error = library.errorMessage { Text(error).foregroundStyle(PocketTheme.accent).font(.footnote) }
                    Rectangle().fill(PocketTheme.hairline).frame(height: 1)
                    Button("Delete photo", role: .destructive) { confirmingDelete = true }
                        .frame(minHeight: 44).accessibilityIdentifier("photo.delete")
                        .disabled(library.isMutating)
                }
                .padding(24)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            } else { Text("This photo is no longer in Rolls.").padding(28) }
        }
        .background(PocketTheme.graphite)
        .foregroundStyle(PocketTheme.paper)
        .navigationTitle("Print")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this photo from POCKETROLL?", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("Delete original and copies", role: .destructive) {
                Task {
                    if await library.delete(id) { dismiss() }
                }
            }
        } message: {
            Text("This removes the original and its processed files from Rolls. Copies already saved or shared elsewhere remain.")
        }
    }
}

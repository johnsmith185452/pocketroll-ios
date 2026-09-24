import SwiftUI

struct RevealedPhotoControls: View {
    let photo: CapturedPhoto
    let model: CameraController
    let library: LibraryController
    let openRolls: () -> Void
    @State private var exporter: ExportController

    init(photo: CapturedPhoto, model: CameraController, library: LibraryController, openRolls: @escaping () -> Void) {
        self.photo = photo
        self.model = model
        self.library = library
        self.openRolls = openRolls
        _exporter = State(initialValue: ExportController(exports: library.archive))
    }

    var body: some View {
        VStack(spacing: 12) {
            FilmPicker(selection: model.film) { stock in
                Task { if await library.selectFilm(stock, for: photo.id) { model.selectFilm(stock) } }
            }
            .disabled(library.isMutating || exporter.isOccupied)
            PhotoExportControls(photoID: photo.id, controller: exporter)
                .disabled(library.isMutating)
                .tint(PocketTheme.paper)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 20) { navigation }
                VStack(spacing: 12) { navigation }
            }
            .disabled(library.isMutating || exporter.isOccupied)
            if let error = library.errorMessage { Text(error).font(.footnote).foregroundStyle(PocketTheme.accent) }
        }
    }

    @ViewBuilder private var navigation: some View {
        InstrumentButton(title: "Next photo") { Task { await model.nextPhoto() } }
            .accessibilityIdentifier("photo.next")
        Button(action: openRolls) {
            Image(systemName: "rectangle.stack").font(.system(size: 19, weight: .light)).frame(width: 44, height: 44)
        }
        .foregroundStyle(PocketTheme.paper)
        .accessibilityLabel("Rolls").accessibilityIdentifier("camera.rolls")
    }
}

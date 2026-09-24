import SwiftUI

struct RollsScreen: View {
    let library: LibraryController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var rolls: [Int] { Set(library.photos.map(\.roll)).sorted(by: >) }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        TechnicalLabel("POCKETROLL / CONTACT SHEETS")
                        Text("Rolls").font(.system(.largeTitle, design: .monospaced).weight(.medium))
                        Text("\(library.photos.count) kept · 24 exposures per roll")
                            .font(.subheadline).foregroundStyle(PocketTheme.secondary)
                    }
                    if let error = library.errorMessage {
                        CameraNotice(title: "Rolls needs attention", message: error, actionTitle: "Retry") { Task { await library.reload() } }
                    }
                    if let notice = library.notice { Text(notice).font(.footnote).foregroundStyle(PocketTheme.accent) }
                    if library.isLoading { ProgressView("Opening Rolls").tint(PocketTheme.paper) }
                    if library.hasLoaded, library.photos.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Rectangle().fill(PocketTheme.hairline).frame(height: 1)
                            Text("A little light, kept.").font(.title2)
                            Text("Your first photo starts Roll 01. Every original stays here, with its film and favorites.")
                                .foregroundStyle(PocketTheme.secondary)
                        }
                        .padding(.vertical, 24)
                        .accessibilityElement(children: .contain)
                        .accessibilityIdentifier("rolls.empty")
                    }
                    ForEach(rolls, id: \.self) { roll in
                        let photos = library.photos.filter { $0.roll == roll }
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                TechnicalLabel(String(format: "ROLL %02d", roll), color: PocketTheme.paper)
                                Spacer()
                                TechnicalLabel("\(photos.count) KEPT")
                            }
                            Rectangle().fill(PocketTheme.hairline).frame(height: 1)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: dynamicTypeSize.isAccessibilitySize ? 240 : 120), spacing: 14)], spacing: 20) {
                                ForEach(photos) { photo in
                                    NavigationLink(value: photo.id) { RollThumbnail(photo: photo, archive: library.archive) }
                                        .buttonStyle(.plain)
                                        .accessibilityIdentifier("rolls.photo.\(photo.id.uuidString)")
                                }
                            }
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(PocketTheme.graphite)
            .foregroundStyle(PocketTheme.paper)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Camera") { dismiss() }.accessibilityIdentifier("rolls.close")
                }
            }
            .toolbarBackground(PocketTheme.graphite, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in PhotoDetailScreen(id: id, library: library) }
        }
        .tint(PocketTheme.paper)
        .preferredColorScheme(.dark)
        .task { await library.reload() }
    }
}

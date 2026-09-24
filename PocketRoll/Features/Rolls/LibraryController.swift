import Foundation
import Observation

@MainActor
@Observable
final class LibraryController {
    let archive: PhotoArchive
    private(set) var photos: [LibraryPhoto] = []
    private(set) var isLoading = false
    private(set) var isMutating = false
    private(set) var hasLoaded = false
    private(set) var notice: String?
    private(set) var errorMessage: String?

    init(archive: PhotoArchive) { self.archive = archive }

    func reload() async {
        guard !isLoading, !isMutating else { return }
        isLoading = true
        defer { isLoading = false }
        do { try await refresh(); errorMessage = nil }
        catch { errorMessage = "Rolls could not be opened. Your saved files are preserved. \(error.localizedDescription)" }
    }

    func selectFilm(_ film: FilmStock, for id: UUID) async -> Bool {
        await mutate { try await self.archive.setFilm(film, for: id) }
    }

    func favorite(_ photo: LibraryPhoto) async {
        _ = await mutate { try await self.archive.setFavorite(!photo.isFavorite, for: photo.id) }
    }

    func delete(_ id: UUID) async -> Bool {
        let succeeded = await mutate { try await self.archive.delete(id) }
        await FilmEngine.shared.clearCaches()
        return succeeded
    }

    private func mutate(_ operation: () async throws -> Void) async -> Bool {
        guard !isMutating, !isLoading else { return false }
        isMutating = true
        defer { isMutating = false }
        do {
            try await operation()
            try await refresh()
            errorMessage = nil
            return true
        } catch {
            // A delete can commit its metadata but leave file cleanup pending. Reflect actual state.
            let message = error.localizedDescription
            do { try await refresh() }
            catch { notice = "Refresh Rolls to check the saved state." }
            errorMessage = message
            return false
        }
    }

    private func refresh() async throws {
        let snapshot = try await archive.snapshot()
        photos = snapshot.photos
        notice = snapshot.recoveryNotice
        hasLoaded = true
    }
}

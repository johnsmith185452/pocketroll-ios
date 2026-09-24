import Foundation

struct LibraryPhoto: Identifiable, Equatable, Sendable {
    let capture: CapturedPhoto
    let roll: Int
    let exposure: Int
    let film: FilmStock
    let isFavorite: Bool
    let isMissing: Bool

    var id: UUID { capture.id }
}

struct LibrarySnapshot: Sendable {
    let photos: [LibraryPhoto]
    let recoveryNotice: String?
}

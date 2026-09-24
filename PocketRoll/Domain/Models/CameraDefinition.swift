import Foundation

struct CameraDefinition: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let character: String
    let stocks: [FilmStock]
    let defaultStock: FilmStock
    let maximumZoom: Double

    static let pocket01 = CameraDefinition(
        id: "pocket-01", name: "POCKET 01", character: "A little camera for the everyday.",
        stocks: [.p400, .milk, .mono], defaultStock: .p400, maximumZoom: 3
    )

    // Only implemented cameras belong on the shelf. Future definitions share capture infrastructure.
    static let available: [CameraDefinition] = [.pocket01]
}

import Foundation

enum FilmStock: String, CaseIterable, Identifiable, Codable, Sendable {
    case p400 = "P400"
    case milk = "MILK"
    case mono = "MONO"

    var id: String { rawValue }
    var category: String { self == .mono ? "BLACK & WHITE" : "COLOR NEGATIVE" }
    var character: String {
        switch self {
        case .p400: "Warm color. Soft highlights."
        case .milk: "Creamy light. Gentle color."
        case .mono: "Quiet grain. Clear separation."
        }
    }
}

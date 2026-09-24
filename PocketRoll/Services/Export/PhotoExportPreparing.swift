import Foundation

struct PreparedExport: Identifiable, Equatable, Sendable {
    let id: UUID
    let url: URL
    let stock: FilmStock
}

protocol PhotoExportPreparing: Sendable {
    func prepareExport(for id: UUID) async throws -> PreparedExport
    func discardExport(_ id: UUID) async throws
}

protocol FilmDerivativeRendering: Sendable {
    func derivative(_ photo: CapturedPhoto, stock: FilmStock) async throws -> URL
}

enum PhotoExportError: LocalizedError {
    case preparing

    var errorDescription: String? {
        switch self {
        case .preparing: "This photo is preparing an export. Try again when it finishes."
        }
    }
}

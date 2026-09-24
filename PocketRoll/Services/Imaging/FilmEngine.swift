import CoreImage
import Foundation
import ImageIO

actor FilmEngine: FilmDerivativeRendering {
    static let shared = FilmEngine()
    static let recipeVersion = 2

    private let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
    private var renderingContext: CIContext?
    private var previews: [PreviewKey: CGImage] = [:]
    private var recentKeys: [PreviewKey] = []
    private var previewBytes = 0

    func preview(_ photo: CapturedPhoto, stock: FilmStock, maximumDimension: Int = 1400) async throws -> CGImage {
        guard (1...1600).contains(maximumDimension) else { throw FilmProcessingError.invalidImage }
        try Task.checkCancellation()
        let key = PreviewKey(url: photo.originalURL, stock: stock, dimension: maximumDimension)
        if let image = previews[key] {
            touch(key)
            return image
        }
        let thumbnail = try await ThumbnailLoader.shared.load(photo.originalURL, maximumDimension: maximumDimension)
        try Task.checkCancellation()
        let image = try FilmRecipe.apply(stock, to: CIImage(cgImage: thumbnail))
        guard let result = context().createCGImage(image, from: image.extent, format: .RGBA8, colorSpace: colorSpace) else {
            throw FilmProcessingError.renderFailed
        }
        try Task.checkCancellation()
        cache(result, for: key)
        return result
    }

    func derivative(_ photo: CapturedPhoto, stock: FilmStock) throws -> URL {
        try Task.checkCancellation()
        guard photo.originalURL.isFileURL else { throw FilmProcessingError.invalidImage }
        let directory = photo.originalURL.deletingLastPathComponent().appending(path: "derivatives", directoryHint: .isDirectory)
        let destination = directory.appending(path: "\(stock.rawValue.lowercased())-v\(Self.recipeVersion).jpg")
        let manager = FileManager.default
        if manager.fileExists(atPath: destination.path) { return destination }
        guard let source = CIImage(contentsOf: photo.originalURL, options: [.applyOrientationProperty: true]),
              !source.extent.isInfinite, !source.extent.isEmpty,
              source.extent.width.isFinite, source.extent.height.isFinite else {
            throw FilmProcessingError.invalidImage
        }
        let normalized = source.transformed(by: CGAffineTransform(translationX: -source.extent.minX, y: -source.extent.minY))
        let image = try FilmRecipe.apply(stock, to: normalized)
        try manager.createDirectory(at: directory, withIntermediateDirectories: true)
        let temporary = directory.appending(path: UUID().uuidString + ".partial")
        do {
            let quality = CIImageRepresentationOption(rawValue: kCGImageDestinationLossyCompressionQuality as String)
            try context().writeJPEGRepresentation(of: image, to: temporary, colorSpace: colorSpace, options: [quality: 0.94])
            try Task.checkCancellation()
            try manager.setAttributes([.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: temporary.path)
            try manager.moveItem(at: temporary, to: destination)
        } catch {
            try? manager.removeItem(at: temporary)
            throw error
        }
        return destination
    }

    func clearCaches() {
        previews.removeAll()
        recentKeys.removeAll()
        previewBytes = 0
        renderingContext?.clearCaches()
    }

    private func context() -> CIContext {
        if let renderingContext { return renderingContext }
        // Lazy creation occurs on this actor, never during view initialization.
        let created = CIContext(options: [.workingColorSpace: colorSpace, .outputColorSpace: colorSpace, .cacheIntermediates: false])
        renderingContext = created
        return created
    }

    private func cache(_ image: CGImage, for key: PreviewKey) {
        if let previous = previews.updateValue(image, forKey: key) { previewBytes -= previous.bytesPerRow * previous.height }
        previewBytes += image.bytesPerRow * image.height
        touch(key)
        while previewBytes > 24 * 1024 * 1024 || recentKeys.count > 6 {
            let oldest = recentKeys.removeFirst()
            if let removed = previews.removeValue(forKey: oldest) { previewBytes -= removed.bytesPerRow * removed.height }
        }
    }

    private func touch(_ key: PreviewKey) {
        recentKeys.removeAll { $0 == key }
        recentKeys.append(key)
    }

    private struct PreviewKey: Hashable {
        let url: URL
        let stock: FilmStock
        let dimension: Int
    }
}

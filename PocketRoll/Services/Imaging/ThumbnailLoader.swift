import CoreGraphics
import Foundation
import ImageIO

actor ThumbnailLoader {
    static let shared = ThumbnailLoader()

    func load(_ url: URL, maximumDimension: Int = 1400) throws -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: maximumDimension,
                kCGImageSourceShouldCacheImmediately: true
              ] as CFDictionary) else {
            throw CameraServiceError.emptyCapture
        }
        return image
    }
}

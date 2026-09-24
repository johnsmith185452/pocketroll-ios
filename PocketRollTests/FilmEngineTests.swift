import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import PocketRoll

@MainActor
final class FilmEngineTests: XCTestCase {
    func testGrainDoesNotCreateBrightSpecklesOnAUniformMidtone() throws {
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let context = CIContext(options: [.workingColorSpace: space, .outputColorSpace: space])
        for size in [128, 360] {
            let extent = CGRect(x: 0, y: 0, width: CGFloat(size), height: CGFloat(size))
            let source = CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: extent)
            for stock in FilmStock.allCases {
                let result = try FilmRecipe.apply(stock, to: source)
                let image = try XCTUnwrap(context.createCGImage(result, from: extent, format: .RGBA8, colorSpace: space))
                let bytes = try pixels(image)
                let reds = stride(from: 0, to: bytes.count, by: 4).map { Int(bytes[$0]) }
                let low = try XCTUnwrap(reds.min())
                let high = try XCTUnwrap(reds.max())
                XCTAssertLessThanOrEqual(high - low, 32, "\(stock.rawValue) at \(size)px: uniform midtone range \(low)...\(high) contains excessive grain outliers.")
            }
        }
    }

    func testEachFilmProducesDistinctPixelsAndMonoHasNeutralChannels() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let engine = FilmEngine()
        var outputs: [FilmStock: [UInt8]] = [:]
        for stock in FilmStock.allCases {
            let image = try await engine.preview(fixture.photo, stock: stock)
            XCTAssertEqual(image.width, 120)
            XCTAssertEqual(image.height, 80)
            outputs[stock] = try pixels(image)
        }
        XCTAssertNotEqual(outputs[.p400], outputs[.milk])
        XCTAssertNotEqual(outputs[.p400], outputs[.mono])
        let mono = try XCTUnwrap(outputs[.mono])
        for index in stride(from: 0, to: mono.count, by: 4) {
            XCTAssertLessThanOrEqual(abs(Int(mono[index]) - Int(mono[index + 1])), 1)
            XCTAssertLessThanOrEqual(abs(Int(mono[index]) - Int(mono[index + 2])), 1)
            XCTAssertEqual(mono[index + 3], 255)
        }
        XCTAssertEqual(try Data(contentsOf: fixture.photo.originalURL), fixture.original)
    }

    func testPreviewBoundsAndExifOrientationAreRespected() async throws {
        let fixture = try makeFixture(orientation: .right)
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let image = try await FilmEngine().preview(fixture.photo, stock: .p400, maximumDimension: 60)
        XCTAssertEqual(image.width, 40)
        XCTAssertEqual(image.height, 60)
    }

    func testFullResolutionDerivativesAreSeparateOrientedAndStripLocation() async throws {
        let fixture = try makeFixture(orientation: .right)
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let engine = FilmEngine()
        var destinations = Set<URL>()
        for stock in FilmStock.allCases {
            let url = try await engine.derivative(fixture.photo, stock: stock)
            XCTAssertNotEqual(url, fixture.photo.originalURL)
            XCTAssertEqual(url.deletingLastPathComponent().lastPathComponent, "derivatives")
            destinations.insert(url)
            let source = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
            let properties = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any])
            XCTAssertEqual(properties[kCGImagePropertyPixelWidth as String] as? Int, 80)
            XCTAssertEqual(properties[kCGImagePropertyPixelHeight as String] as? Int, 120)
            XCTAssertNil(properties[kCGImagePropertyGPSDictionary as String])
            let orientation = properties[kCGImagePropertyOrientation as String] as? Int ?? 1
            XCTAssertEqual(orientation, 1)
            let first = try Data(contentsOf: url)
            let cached = try await engine.derivative(fixture.photo, stock: stock)
            XCTAssertEqual(try Data(contentsOf: cached), first)
        }
        XCTAssertEqual(destinations.count, 3)
        XCTAssertEqual(try Data(contentsOf: fixture.photo.originalURL), fixture.original)
    }

    func testCancelledRenderingDoesNotPublishADerivative() async throws {
        let fixture = try makeFixture()
        defer { try? FileManager.default.removeItem(at: fixture.root) }
        let engine = FilmEngine()
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await engine.derivative(fixture.photo, stock: .milk)
        }
        do {
            _ = try await task.value
            XCTFail("Cancelled rendering should not publish a file.")
        } catch is CancellationError {
            XCTAssertFalse(FileManager.default.fileExists(atPath: fixture.root.appending(path: "derivatives").path))
        }
        XCTAssertEqual(try Data(contentsOf: fixture.photo.originalURL), fixture.original)
    }

    func testInvalidSourceAndPreviewSizeFailWithoutTouchingOriginal() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appending(path: "original.jpg")
        let invalid = Data([1, 2, 3])
        try invalid.write(to: url)
        let photo = CapturedPhoto(id: UUID(), createdAt: Date(), originalURL: url)
        let engine = FilmEngine()
        do {
            _ = try await engine.derivative(photo, stock: .p400)
            XCTFail("Invalid JPEG must not create a derivative.")
        } catch { XCTAssertEqual(try Data(contentsOf: url), invalid) }
        do {
            _ = try await engine.preview(photo, stock: .p400, maximumDimension: 0)
            XCTFail("Invalid preview bounds must be rejected.")
        } catch { XCTAssertEqual(try Data(contentsOf: url), invalid) }
    }

    private func makeFixture(orientation: CGImagePropertyOrientation = .up) throws -> (root: URL, photo: CapturedPhoto, original: Data) {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let context = try XCTUnwrap(CGContext(data: nil, width: 120, height: 80, bitsPerComponent: 8, bytesPerRow: 480,
                                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        for index in 0..<6 {
            context.setFillColor(CGColor(red: CGFloat(index) / 6, green: 0.4, blue: CGFloat(6 - index) / 7, alpha: 1))
            context.fill(CGRect(x: CGFloat(index * 20), y: 0, width: 20, height: 80))
        }
        let image = try XCTUnwrap(context.makeImage())
        let data = NSMutableData()
        let destination = try XCTUnwrap(CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil))
        let metadata: [CFString: Any] = [
            kCGImagePropertyOrientation: orientation.rawValue,
            kCGImagePropertyGPSDictionary: [kCGImagePropertyGPSLatitude: 0.0, kCGImagePropertyGPSLatitudeRef: "N", kCGImagePropertyGPSLongitude: 0.0, kCGImagePropertyGPSLongitudeRef: "E"]
        ]
        CGImageDestinationAddImage(destination, image, metadata as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        let original = data as Data
        let url = root.appending(path: "original.jpg")
        try original.write(to: url)
        return (root, CapturedPhoto(id: UUID(), createdAt: Date(), originalURL: url), original)
    }

    private func pixels(_ image: CGImage) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(CGContext(data: buffer.baseAddress, width: image.width, height: image.height,
                                                bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(image.width), height: CGFloat(image.height)))
        }
        return bytes
    }
}

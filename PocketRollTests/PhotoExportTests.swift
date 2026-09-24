import Foundation
import XCTest
import UIKit
@testable import PocketRoll

@MainActor
final class PhotoExportTests: XCTestCase {
    func testExportUsesSelectedFilmPreservesOriginalAndSurvivesRollsDeletion() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let archive = try await Task.detached { try PhotoArchive(root: root) }.value
        let image = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 160)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 120, height: 160))
        }
        let data = try XCTUnwrap(image.jpegData(compressionQuality: 0.95))
        let capture = try await archive.save(PendingCapture(data: data))
        try await archive.setFilm(.mono, for: capture.id)
        let exported = try await archive.prepareExport(for: capture.id)
        XCTAssertEqual(exported.stock, .mono)
        XCTAssertEqual(try Data(contentsOf: capture.originalURL), data)
        XCTAssertNotNil(UIImage(contentsOfFile: exported.url.path))
        try await archive.delete(capture.id)
        XCTAssertTrue(FileManager.default.fileExists(atPath: exported.url.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: capture.originalURL.path))
        try await archive.discardExport(exported.id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: exported.url.path))
    }

    func testDeleteAndDuplicateExportAreRejectedDuringRenderingThenRecover() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let renderer = PausedRenderer()
        let archive = try await Task.detached { try PhotoArchive(root: root, renderer: renderer) }.value
        let photo = try await archive.save(PendingCapture(data: Data([1, 2, 3])))
        let pending = Task { try await archive.prepareExport(for: photo.id) }
        await renderer.waitUntilStarted()
        do { try await archive.delete(photo.id); XCTFail("Deletion must wait for the render lease.") }
        catch { XCTAssertTrue(error is PhotoExportError) }
        do { _ = try await archive.prepareExport(for: photo.id); XCTFail("Duplicate render must be rejected.") }
        catch { XCTAssertTrue(error is PhotoExportError) }
        XCTAssertTrue(FileManager.default.fileExists(atPath: photo.originalURL.path))
        await renderer.resume()
        let output = try await pending.value
        try await archive.delete(photo.id)
        XCTAssertEqual(try Data(contentsOf: output.url), Data([1, 2, 3]))
        try await archive.discardExport(output.id)
    }

    func testCancelledRenderReleasesDeletionLeaseAndCreatesNoExportCopy() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let renderer = PausedRenderer()
        let archive = try await Task.detached { try PhotoArchive(root: root, renderer: renderer) }.value
        let photo = try await archive.save(PendingCapture(data: Data([4])))
        let pending = Task { try await archive.prepareExport(for: photo.id) }
        await renderer.waitUntilStarted()
        pending.cancel()
        await renderer.resume()
        do { _ = try await pending.value; XCTFail("Cancelled rendering must not publish an export.") }
        catch { XCTAssertTrue(error is CancellationError) }
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.appending(path: ".Exports").path))
        try await archive.delete(photo.id)
        let snapshot = try await archive.snapshot()
        XCTAssertTrue(snapshot.photos.isEmpty)
    }

    func testExpiredTemporaryCopiesCleanUpWithoutRemovingNewCopiesOrOtherFiles() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let files = ExportFiles(root: root.appending(path: "exports"))
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let original = root.appending(path: "original.jpg")
        try Data([5]).write(to: original)
        let old = try files.copy(original, stock: .p400)
        let fresh = try files.copy(original, stock: .milk)
        let now = Date()
        try FileManager.default.setAttributes([.creationDate: now.addingTimeInterval(-172_800)], ofItemAtPath: old.url.deletingLastPathComponent().path)
        try files.removeExpired(now: now)
        XCTAssertFalse(FileManager.default.fileExists(atPath: old.url.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: fresh.url.path))
        XCTAssertEqual(try Data(contentsOf: original), Data([5]))
    }
}

private actor PausedRenderer: FilmDerivativeRendering {
    private var started = false
    private var startedWaiter: CheckedContinuation<Void, Never>?
    private var release: CheckedContinuation<Void, Never>?

    func derivative(_ photo: CapturedPhoto, stock: FilmStock) async -> URL {
        started = true
        startedWaiter?.resume()
        startedWaiter = nil
        await withCheckedContinuation { release = $0 }
        return photo.originalURL
    }

    func waitUntilStarted() async {
        if !started { await withCheckedContinuation { startedWaiter = $0 } }
    }

    func resume() { release?.resume(); release = nil }
}

import Foundation
import XCTest
import UIKit
@testable import PocketRoll

@MainActor
final class PhotoArchiveTests: XCTestCase {
    private func temporaryRoot() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    private func archive(_ root: URL) async throws -> PhotoArchive {
        try await Task.detached { try PhotoArchive(root: root) }.value
    }

    func testRoundTripPersistsFilmFavoriteAndOriginalAcrossContainerReload() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let first = try await archive(root)
        let capture = PendingCapture(data: Data([1, 2, 3]), film: .milk)
        let photo = try await first.save(capture)
        try await first.setFilm(.mono, for: photo.id)
        try await first.setFavorite(true, for: photo.id)
        _ = try await first.save(capture)

        let reloaded = try await archive(root)
        let snapshot = try await reloaded.snapshot()
        let saved = try XCTUnwrap(snapshot.photos.first)
        XCTAssertEqual(snapshot.photos.count, 1)
        XCTAssertEqual(saved.film, .mono)
        XCTAssertTrue(saved.isFavorite)
        XCTAssertEqual(saved.capture, photo)
        XCTAssertEqual(saved.exposure, 1)
        XCTAssertEqual(try Data(contentsOf: photo.originalURL), capture.data)
    }

    func testRollBoundaryAndDeletionNeverReuseExposureNumbers() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try await archive(root)
        var captures: [CapturedPhoto] = []
        for index in 0..<25 {
            captures.append(try await store.save(PendingCapture(data: Data([UInt8(index)]))))
        }
        var snapshot = try await store.snapshot()
        XCTAssertEqual(snapshot.photos.filter { $0.roll == 1 }.count, 24)
        let last = try XCTUnwrap(snapshot.photos.first)
        XCTAssertEqual(last.roll, 2)
        XCTAssertEqual(last.exposure, 1)
        try await store.delete(last.id)
        _ = try await store.save(PendingCapture(data: Data([99])))
        snapshot = try await store.snapshot()
        XCTAssertEqual(snapshot.photos.first?.roll, 2)
        XCTAssertEqual(snapshot.photos.first?.exposure, 2)
        XCTAssertFalse(FileManager.default.fileExists(atPath: last.capture.originalURL.deletingLastPathComponent().path))
        XCTAssertEqual(try Data(contentsOf: captures[0].originalURL), Data([0]))
    }

    func testRecoversOriginalWithoutMetadataAndLegacyOriginalWithoutJournal() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let pending = PendingCapture(data: Data([4, 5, 6]), createdAt: Date(timeIntervalSince1970: 1_000), film: .milk)
        let originalStore = OriginalPhotoStore(root: root)
        let orphan = try await originalStore.save(pending)
        let legacyID = UUID()
        let legacyDirectory = root.appending(path: legacyID.uuidString)
        try FileManager.default.createDirectory(at: legacyDirectory, withIntermediateDirectories: true)
        try Data([7, 8]).write(to: legacyDirectory.appending(path: "original.jpg"))
        let store = try await archive(root)
        let snapshot = try await store.snapshot()
        XCTAssertEqual(snapshot.photos.count, 2)
        XCTAssertEqual(snapshot.photos.first { $0.id == orphan.id }?.film, .milk)
        XCTAssertEqual(snapshot.photos.first { $0.id == orphan.id }?.capture.createdAt, pending.createdAt)
        XCTAssertTrue(snapshot.photos.contains { $0.id == legacyID && !$0.isMissing })
        _ = try await store.save(pending)
        let again = try await store.snapshot()
        XCTAssertEqual(again.photos.count, 2)
    }

    func testInterruptedDeleteRestoresUncommittedFilesAndFinishesCommittedCleanup() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try await archive(root)
        let capture = PendingCapture(data: Data([10, 11]))
        let photo = try await store.save(capture)
        let files = PhotoFiles(root: root)
        XCTAssertTrue(try files.stageDeletion(photo.id))
        let afterRecovery = try await store.snapshot()
        XCTAssertFalse(try XCTUnwrap(afterRecovery.photos.first).isMissing)
        XCTAssertEqual(try Data(contentsOf: photo.originalURL), capture.data)

        let deletedID = UUID()
        let pendingPurge = files.trash.appending(path: deletedID.uuidString)
        try FileManager.default.createDirectory(at: pendingPurge, withIntermediateDirectories: true)
        try Data([99]).write(to: pendingPurge.appending(path: "original.jpg"))
        _ = try await store.snapshot()
        XCTAssertFalse(FileManager.default.fileExists(atPath: pendingPurge.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: photo.originalURL.path))
    }

    func testMissingOriginalRemainsVisibleAndIncompleteSaveIsNotIndexed() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try await archive(root)
        let photo = try await store.save(PendingCapture(data: Data([12])))
        try FileManager.default.removeItem(at: photo.originalURL)
        let unfinished = root.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: unfinished, withIntermediateDirectories: true)
        try Data([13]).write(to: unfinished.appending(path: "unfinished.partial"))
        let snapshot = try await store.snapshot()
        XCTAssertEqual(snapshot.photos.count, 1)
        XCTAssertTrue(try XCTUnwrap(snapshot.photos.first).isMissing)
        try await store.delete(photo.id)
        let empty = try await store.snapshot()
        XCTAssertTrue(empty.photos.isEmpty)
        XCTAssertTrue(FileManager.default.fileExists(atPath: unfinished.path))
    }

    func testDeleteFailureKeepsMetadataAndOriginal() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try await archive(root)
        let photo = try await store.save(PendingCapture(data: Data([14])))
        // A conflicting destination reproduces an actual file-move failure before metadata deletion.
        let collision = PhotoFiles(root: root).trash.appending(path: photo.id.uuidString)
        try FileManager.default.createDirectory(at: collision, withIntermediateDirectories: true)
        do {
            try await store.delete(photo.id)
            XCTFail("Deletion must fail when it cannot safely stage the original.")
        } catch {
            let snapshot = try await store.snapshot()
            XCTAssertEqual(snapshot.photos.count, 1)
            XCTAssertFalse(try XCTUnwrap(snapshot.photos.first).isMissing)
            XCTAssertEqual(try Data(contentsOf: photo.originalURL), Data([14]))
        }
    }

    func testMetadataFailurePreservesDurableOriginalForRecovery() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let writable = try await archive(root)
        _ = try await writable.save(PendingCapture(data: Data([20])))
        let readOnly = try await Task.detached { try PhotoArchive(root: root, allowsSave: false) }.value
        let pending = PendingCapture(data: Data([21, 22]), film: .mono)
        do {
            _ = try await readOnly.save(pending)
            XCTFail("A read-only metadata store must reject a save.")
        } catch {
            XCTAssertEqual(try Data(contentsOf: PhotoFiles(root: root).original(pending.id)), pending.data)
        }
        let recovered = try await writable.snapshot()
        XCTAssertEqual(recovered.photos.count, 2)
        XCTAssertEqual(recovered.photos.first { $0.id == pending.id }?.film, .mono)
        _ = try await writable.save(pending)
        let retried = try await writable.snapshot()
        XCTAssertEqual(retried.photos.count, 2)
    }

    func testThumbnailIsBoundedCachedAndRemovedWithOriginal() async throws {
        let root = temporaryRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let store = try await archive(root)
        let image = UIGraphicsImageRenderer(size: CGSize(width: 800, height: 600)).image { context in
            UIColor.orange.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 800, height: 600))
        }
        let data = try XCTUnwrap(image.jpegData(compressionQuality: 0.9))
        let photo = try await store.save(PendingCapture(data: data))
        let thumbnail = try await store.thumbnail(for: photo.id, stock: .milk)
        XCTAssertLessThanOrEqual(max(thumbnail.width, thumbnail.height), 360)
        let directory = photo.originalURL.deletingLastPathComponent()
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.appending(path: "thumbnails").path)
        XCTAssertEqual(files.count, 1)
        XCTAssertEqual(try Data(contentsOf: photo.originalURL), data)
        try await store.delete(photo.id)
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path))
        do {
            _ = try await store.thumbnail(for: photo.id, stock: .milk)
            XCTFail("Deleted photos must not recreate cached files.")
        } catch {
            XCTAssertFalse(FileManager.default.fileExists(atPath: directory.path))
        }
    }
}

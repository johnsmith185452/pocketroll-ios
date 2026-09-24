import Foundation
import XCTest
@testable import PocketRoll

@MainActor
final class OriginalPhotoStoreTests: XCTestCase {
    func testPreservesOriginalBytesAndCaptureIdentity() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = OriginalPhotoStore(root: root)
        let capture = PendingCapture(data: Data([0xFF, 0xD8, 0x01, 0xFF, 0xD9]))
        let saved = try await store.save(capture)

        XCTAssertEqual(try Data(contentsOf: saved.originalURL), capture.data)
        XCTAssertEqual(saved.id, capture.id)
        XCTAssertEqual(saved.createdAt, capture.createdAt)
        let files = try FileManager.default.contentsOfDirectory(atPath: saved.originalURL.deletingLastPathComponent().path)
        XCTAssertEqual(Set(files), ["original.jpg", "capture.json"])
    }

    func testExistingOriginalCannotBeOverwritten() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = OriginalPhotoStore(root: root)
        let first = PendingCapture(data: Data([1, 2, 3]))
        let saved = try await store.save(first)
        do {
            _ = try await store.save(PendingCapture(data: Data([9]), id: first.id))
            XCTFail("A second write to an original must fail.")
        } catch {
            XCTAssertEqual(try Data(contentsOf: saved.originalURL), first.data)
        }
    }

    func testRejectsEmptyCaptureWithoutCreatingAnOriginal() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = OriginalPhotoStore(root: root)
        do {
            _ = try await store.save(PendingCapture(data: Data()))
            XCTFail("Empty captures must not be stored.")
        } catch {
            XCTAssertFalse(FileManager.default.fileExists(atPath: root.path))
        }
    }

    func testRetryAfterOriginalWriteIsIdempotent() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let store = OriginalPhotoStore(root: root)
        let capture = PendingCapture(data: Data([1, 2, 3]), film: .milk)
        let first = try await store.save(capture)
        let retried = try await store.save(capture)
        XCTAssertEqual(first, retried)
        XCTAssertEqual(try Data(contentsOf: first.originalURL), capture.data)
    }
}

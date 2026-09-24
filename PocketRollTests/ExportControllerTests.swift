import Foundation
import XCTest
@testable import PocketRoll

@MainActor
final class ExportControllerTests: XCTestCase {
    func testDeniedAndRestrictedAccessNeverPrepareOrWritePhotos() async {
        for permission in [PhotosPermission.denied, .restricted] {
            let exports = ExportStub()
            let photos = PhotosStub(permission: permission)
            let controller = ExportController(exports: exports, photos: photos)
            await controller.save(UUID())
            let count = await exports.preparedCount
            let writes = await photos.saves
            let requests = await photos.requests
            XCTAssertEqual(count, 0)
            XCTAssertEqual(writes, 0)
            XCTAssertEqual(requests, 0)
            XCTAssertEqual(controller.canOpenSettings, permission == .denied)
            XCTAssertNotNil(controller.message)
            XCTAssertFalse(controller.isBusy)
        }
    }

    func testExplicitSaveRequestsPermissionThenCleansSuccessfulExport() async {
        let exports = ExportStub()
        let photos = PhotosStub(permission: .notDetermined)
        let controller = ExportController(exports: exports, photos: photos)
        let before = await photos.requests
        XCTAssertEqual(before, 0)
        await controller.save(UUID())
        let requests = await photos.requests
        let writes = await photos.saves
        let discarded = await exports.discarded
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(writes, 1)
        XCTAssertEqual(discarded.count, 1)
        XCTAssertEqual(controller.message, "MILK saved to Photos.")
        XCTAssertFalse(controller.isOccupied)
    }

    func testFailedPhotosWriteCleansCopyAndCanRetry() async {
        let exports = ExportStub()
        let photos = PhotosStub(permission: .authorized, failSave: true)
        let controller = ExportController(exports: exports, photos: photos)
        await controller.save(UUID())
        let discarded = await exports.discarded
        XCTAssertEqual(discarded.count, 1)
        XCTAssertTrue(controller.message?.contains("safe in Rolls") == true)
        XCTAssertFalse(controller.isBusy)
        await photos.allowSave()
        await controller.save(UUID())
        XCTAssertEqual(controller.message, "MILK saved to Photos.")
    }

    func testRenderFailureNeverWritesPhotosOrPresentsShare() async {
        let exports = ExportStub(failPrepare: true)
        let photos = PhotosStub(permission: .authorized)
        let controller = ExportController(exports: exports, photos: photos)
        await controller.save(UUID())
        let writes = await photos.saves
        XCTAssertEqual(writes, 0)
        await controller.prepareShare(UUID())
        XCTAssertNil(controller.share)
        XCTAssertNotNil(controller.message)
        XCTAssertFalse(controller.isBusy)
    }

    func testSharingRequiresNoPhotosPermissionAndKeepsFileUntilCompletion() async throws {
        let exports = ExportStub()
        let photos = PhotosStub(permission: .denied)
        let controller = ExportController(exports: exports, photos: photos)
        await controller.prepareShare(UUID())
        let file = try XCTUnwrap(controller.share)
        await controller.prepareShare(UUID())
        await controller.save(UUID())
        let count = await exports.preparedCount
        let requests = await photos.requests
        let before = await exports.discarded
        XCTAssertEqual(count, 1)
        XCTAssertEqual(requests, 0)
        XCTAssertTrue(before.isEmpty)
        // UIKit calls completion for cancellation too; only then may the handed-off file be removed.
        await controller.finishedSharing(file, errorMessage: nil)
        let after = await exports.discarded
        XCTAssertEqual(after, [file.id])
        XCTAssertNil(controller.share)
        XCTAssertFalse(controller.isOccupied)
    }

    func testLateShareCompletionCannotReplaceNewSaveResult() async throws {
        let exports = ExportStub()
        let controller = ExportController(exports: exports, photos: PhotosStub(permission: .authorized))
        await controller.prepareShare(UUID())
        let file = try XCTUnwrap(controller.share)
        controller.share = nil // SwiftUI can dismiss before a system activity calls back.
        await controller.save(UUID())
        await controller.finishedSharing(file, errorMessage: "Old activity failed")
        XCTAssertEqual(controller.message, "MILK saved to Photos.")
        let discarded = await exports.discarded
        XCTAssertTrue(discarded.contains(file.id))
    }
}

private actor ExportStub: PhotoExportPreparing {
    var preparedCount = 0
    var discarded: [UUID] = []
    let failPrepare: Bool
    init(failPrepare: Bool = false) { self.failPrepare = failPrepare }

    func prepareExport(for id: UUID) throws -> PreparedExport {
        preparedCount += 1
        if failPrepare { throw CocoaError(.fileReadCorruptFile) }
        return PreparedExport(id: UUID(), url: URL(filePath: "/test-copy.jpg"), stock: .milk)
    }

    func discardExport(_ id: UUID) { discarded.append(id) }
}

private actor PhotosStub: PhotosSaving {
    var permission: PhotosPermission
    var failSave: Bool
    var requests = 0
    var saves = 0
    init(permission: PhotosPermission, failSave: Bool = false) {
        self.permission = permission
        self.failSave = failSave
    }
    func authorization() -> PhotosPermission { permission }
    func requestAuthorization() -> PhotosPermission {
        requests += 1
        permission = .authorized
        return permission
    }
    func save(_ file: URL) throws {
        saves += 1
        if failSave { throw CocoaError(.fileWriteOutOfSpace) }
    }
    func allowSave() { failSave = false }
}

import Foundation
import Photos

enum PhotosPermission: Sendable {
    case notDetermined, authorized, denied, restricted
}

protocol PhotosSaving: Sendable {
    func authorization() async -> PhotosPermission
    func requestAuthorization() async -> PhotosPermission
    func save(_ file: URL) async throws
}

actor PhotosService: PhotosSaving {
    func authorization() -> PhotosPermission {
        permission(PHPhotoLibrary.authorizationStatus(for: .addOnly))
    }

    func requestAuthorization() async -> PhotosPermission {
        permission(await PHPhotoLibrary.requestAuthorization(for: .addOnly))
    }

    func save(_ file: URL) async throws {
        try await PHPhotoLibrary.shared().performChanges {
            PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: file, options: nil)
        }
    }

    private func permission(_ status: PHAuthorizationStatus) -> PhotosPermission {
        switch status {
        case .notDetermined: .notDetermined
        case .authorized, .limited: .authorized
        case .denied: .denied
        case .restricted: .restricted
        @unknown default: .restricted
        }
    }
}

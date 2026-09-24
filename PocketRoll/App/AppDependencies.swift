import Foundation

@MainActor
enum AppDependencies {
    static func session() async throws -> AppSession {
        var root = URL.applicationSupportDirectory.appending(path: "Captures", directoryHint: .isDirectory)
        #if DEBUG && targetEnvironment(simulator)
        if SimulatorCaptureFixture.isEnabled {
            root = URL.cachesDirectory.appending(path: "UITestCaptures/" + SimulatorCaptureFixture.libraryID.uuidString, directoryHint: .isDirectory)
        }
        #endif
        let storageRoot = root
        let archive = try await Task.detached(priority: .userInitiated) { try PhotoArchive(root: storageRoot) }.value
        let library = LibraryController(archive: archive)
        await library.reload()
        #if DEBUG && targetEnvironment(simulator)
        if SimulatorCaptureFixture.isEnabled, let data = SimulatorCaptureFixture.image.jpegData(compressionQuality: 0.95) {
            return AppSession(camera: CameraController(hardware: SimulatorCamera(data: data), originals: archive), library: library)
        }
        #endif
        return AppSession(camera: CameraController(originals: archive), library: library)
    }
}

@MainActor
struct AppSession {
    let camera: CameraController
    let library: LibraryController
}

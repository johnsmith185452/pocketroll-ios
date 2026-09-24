import Foundation
import OSLog

@MainActor
enum AppDependencies {
    static func session() async throws -> AppSession {
        var root = URL.applicationSupportDirectory.appending(path: "Captures", directoryHint: .isDirectory)
        var exportRoot = URL.cachesDirectory.appending(path: "Exports", directoryHint: .isDirectory)
        var preferences = AppPreferences()
        #if DEBUG && targetEnvironment(simulator)
        if SimulatorCaptureFixture.isEnabled {
            root = URL.cachesDirectory.appending(path: "UITestCaptures/" + SimulatorCaptureFixture.libraryID.uuidString, directoryHint: .isDirectory)
            exportRoot = root.appending(path: ".Exports")
            if let defaults = UserDefaults(suiteName: "UITest-" + SimulatorCaptureFixture.libraryID.uuidString) {
                preferences = AppPreferences(defaults: defaults)
            }
        }
        #endif
        let storageRoot = root
        let exportsRoot = exportRoot
        let archive = try await Task.detached(priority: .userInitiated) { try PhotoArchive(root: storageRoot, exportRoot: exportsRoot) }.value
        do { try await archive.removeExpiredExports() }
        catch { Logger(subsystem: "com.endriartono.pocketroll", category: "Export").notice("Temporary export cleanup will retry at next launch.") }
        let library = LibraryController(archive: archive)
        await library.reload()
        let feedback = CaptureFeedbackService(preferences: preferences)
        let development = DevelopmentController(preferences: preferences)
        #if DEBUG && targetEnvironment(simulator)
        if SimulatorCaptureFixture.isEnabled, let data = SimulatorCaptureFixture.image.jpegData(compressionQuality: 0.95) {
            return AppSession(camera: CameraController(hardware: SimulatorCamera(data: data), originals: archive, feedback: feedback, development: development), library: library, preferences: preferences)
        }
        #endif
        return AppSession(camera: CameraController(originals: archive, feedback: feedback, development: development), library: library, preferences: preferences)
    }
}

@MainActor
struct AppSession {
    let camera: CameraController
    let library: LibraryController
    let preferences: AppPreferences
}

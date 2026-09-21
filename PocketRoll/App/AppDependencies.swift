import Foundation

@MainActor
enum AppDependencies {
    static func camera() -> CameraController {
        #if DEBUG && targetEnvironment(simulator)
        if SimulatorCaptureFixture.isEnabled, let data = SimulatorCaptureFixture.image.jpegData(compressionQuality: 0.95) {
            let root = URL.cachesDirectory.appending(path: "UITestCaptures/" + UUID().uuidString, directoryHint: .isDirectory)
            return CameraController(hardware: SimulatorCamera(data: data), originals: OriginalPhotoStore(root: root))
        }
        #endif
        return CameraController()
    }
}

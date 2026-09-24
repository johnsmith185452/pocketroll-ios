#if DEBUG && targetEnvironment(simulator)
import Foundation
import UIKit

// Explicit UI-test input. This entire file is absent from device and Release builds.
@MainActor
enum SimulatorCaptureFixture {
    static var isEnabled: Bool { ProcessInfo.processInfo.arguments.contains("--ui-test-camera") }
    static var reduceMotion: Bool { isEnabled && ProcessInfo.processInfo.arguments.contains("--ui-test-reduce-motion") }
    static let libraryID: UUID = {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "--ui-test-library"), arguments.indices.contains(index + 1),
           let id = UUID(uuidString: arguments[index + 1]) { return id }
        return UUID()
    }()

    static let image: UIImage = UIGraphicsImageRenderer(size: CGSize(width: 600, height: 800)).image { renderer in
        let context = renderer.cgContext
        UIColor(red: 0.80, green: 0.77, blue: 0.68, alpha: 1).setFill()
        context.fill(CGRect(x: 0, y: 0, width: 600, height: 800))
        UIColor(red: 0.22, green: 0.36, blue: 0.41, alpha: 1).setFill()
        context.fill(CGRect(x: 60, y: 60, width: 270, height: 410))
        UIColor(red: 0.85, green: 0.91, blue: 0.91, alpha: 1).setFill()
        context.fill(CGRect(x: 76, y: 76, width: 238, height: 270))
        UIColor(red: 0.60, green: 0.25, blue: 0.13, alpha: 1).setFill()
        context.fillEllipse(in: CGRect(x: 280, y: 350, width: 230, height: 270))
        UIColor(red: 0.19, green: 0.25, blue: 0.13, alpha: 1).setFill()
        context.fill(CGRect(x: 387, y: 200, width: 12, height: 210))
        context.fillEllipse(in: CGRect(x: 370, y: 130, width: 100, height: 170))
        for index in 0..<10 {
            UIColor(white: CGFloat(index) / 9, alpha: 1).setFill()
            context.fill(CGRect(x: CGFloat(40 + index * 52), y: 690, width: 52, height: 70))
        }
    }
}

actor SimulatorCamera: CameraOperating {
    nonisolated let events: AsyncStream<CameraEvent>
    private let continuation: AsyncStream<CameraEvent>.Continuation
    private let data: Data
    private var running = false

    init(data: Data) {
        self.data = data
        let stream = AsyncStream<CameraEvent>.makeStream()
        events = stream.stream
        continuation = stream.continuation
    }

    func authorization() -> CameraAuthorization { .authorized }
    func requestAuthorization() -> Bool { true }
    func start() -> CameraConnection {
        running = true
        return CameraConnection(previewSource: nil, maximumZoom: 3, flashModes: [.off])
    }
    func stop() { running = false }
    func capture(request: CaptureRequest, flash: FlashSetting, rotation: Double) throws -> Data {
        guard running else { throw CameraServiceError.notReady }
        continuation.yield(.shutter(request.id))
        return data
    }
    func zoom(to factor: Double) -> Double { min(max(factor, 1), 3) }
    func focus(x: Double, y: Double) {}
}
#endif

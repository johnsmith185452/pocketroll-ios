import AVFoundation
import Foundation

final class PhotoCaptureDelegate: NSObject, AVCapturePhotoCaptureDelegate, @unchecked Sendable {
    // AVFoundation owns callback threads. All mutable result state is protected by this lock.
    private let lock = NSLock()
    private var result: Result<Data, any Error>?
    private var continuation: CheckedContinuation<Data, any Error>?
    private let shutter: @Sendable () -> Void

    init(continuation: CheckedContinuation<Data, any Error>, shutter: @escaping @Sendable () -> Void) {
        self.continuation = continuation
        self.shutter = shutter
    }

    func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {
        shutter()
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {
        let processed: Result<Data, any Error>
        if let error {
            processed = .failure(error)
        } else if let data = photo.fileDataRepresentation(), !data.isEmpty {
            processed = .success(data)
        } else {
            processed = .failure(CameraServiceError.emptyCapture)
        }
        lock.withLock { result = processed }
    }

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?) {
        finish(error: error)
    }

    func finish(error: (any Error)?) {
        let completion = lock.withLock { () -> (CheckedContinuation<Data, any Error>, Result<Data, any Error>)? in
            guard let continuation else { return nil }
            self.continuation = nil
            let finalResult = error.map { Result<Data, any Error>.failure($0) }
                ?? result ?? .failure(CameraServiceError.emptyCapture)
            return (continuation, finalResult)
        }
        if let (continuation, result) = completion {
            continuation.resume(with: result)
        }
    }
}

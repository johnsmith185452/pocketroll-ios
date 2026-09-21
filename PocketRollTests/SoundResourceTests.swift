import AVFAudio
import XCTest

final class SoundResourceTests: XCTestCase {
    func testOriginalShutterSoundIsBundledAndDecodable() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "pocket-shutter", withExtension: "wav"))
        let file = try AVAudioFile(forReading: url)
        XCTAssertGreaterThan(file.length, 0)
        XCTAssertGreaterThan(file.processingFormat.channelCount, 0)
    }
}

import XCTest

@testable import GaitFit

final class BackgroundAudioManagerTests: XCTestCase {
    func testSilentWAVHeaderAndPayloadAreStandardsCompliant() {
        let data = BackgroundAudioManager.makeSilentWAVData(durationSeconds: 1, sampleRate: 8_000)

        // 44-byte header + (8000 samples/sec * 2 bytes/sample * 1 channel * 1 sec)
        XCTAssertEqual(data.count, 44 + 16_000)

        // RIFF / WAVE markers
        XCTAssertEqual(String(data: data[0..<4], encoding: .ascii), "RIFF")
        XCTAssertEqual(String(data: data[8..<12], encoding: .ascii), "WAVE")
        XCTAssertEqual(String(data: data[12..<16], encoding: .ascii), "fmt ")
        XCTAssertEqual(String(data: data[36..<40], encoding: .ascii), "data")

        // Verify little-endian chunk sizes match actual byte counts
        let riffChunkSize = data.subdata(in: 4..<8).withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
        XCTAssertEqual(Int(riffChunkSize), data.count - 8)

        let dataChunkSize = data.subdata(in: 40..<44).withUnsafeBytes { $0.load(as: UInt32.self).littleEndian }
        XCTAssertEqual(Int(dataChunkSize), 16_000)

        // Verify PCM payload is pure digital silence (all zero bytes)
        let payload = data.subdata(in: 44..<data.count)
        XCTAssertTrue(payload.allSatisfy { $0 == 0 })
    }

    func testSilentWAVClampsInvalidParametersSafely() {
        let clamped = BackgroundAudioManager.makeSilentWAVData(durationSeconds: 0, sampleRate: 0)
        XCTAssertEqual(clamped.count, 44 + 16_000)
    }
}

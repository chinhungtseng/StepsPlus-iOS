import AVFoundation
import Foundation
import OSLog

@MainActor
final class BackgroundAudioManager {
    static let shared = BackgroundAudioManager()

    private static let logger = Logger(subsystem: "com.test.GaitFit", category: "BackgroundAudio")
    private static let silentWAVData = makeSilentWAVData(durationSeconds: 1, sampleRate: 8000)

    private var player: AVAudioPlayer?
    private var isActive = false
    private var interruptionObserver: NSObjectProtocol?

    private init() {
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            queue: .main
        ) { [weak self] notification in
            let typeValue = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            Task { @MainActor [weak self] in
                self?.handleInterruption(typeValue: typeValue)
            }
        }
    }

    nonisolated deinit {}

    func start() {
        isActive = true

        if let player, player.isPlaying {
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, options: .mixWithOthers)
            try session.setActive(true)

            let audioPlayer = try AVAudioPlayer(
                data: Self.silentWAVData,
                fileTypeHint: AVFileType.wav.rawValue
            )
            audioPlayer.numberOfLoops = -1
            audioPlayer.volume = 0.01
            audioPlayer.prepareToPlay()
            audioPlayer.play()
            player = audioPlayer
        } catch {
            Self.logger.error("Failed to start background audio session.")
        }
    }

    func stop() {
        isActive = false
        player?.stop()
        player = nil
        do {
            try AVAudioSession.sharedInstance().setActive(
                false,
                options: .notifyOthersOnDeactivation
            )
        } catch {
            Self.logger.debug("Audio session deactivation skipped.")
        }
    }

    private func handleInterruption(typeValue: UInt?) {
        guard isActive,
            let typeValue,
            let type = AVAudioSession.InterruptionType(rawValue: typeValue)
        else {
            return
        }

        if type == .ended {
            try? AVAudioSession.sharedInstance().setActive(true)
            player?.play()
        }
    }

    /// Generates a standards-compliant uncompressed 16-bit mono PCM silent WAV buffer.
    nonisolated static func makeSilentWAVData(durationSeconds: Int, sampleRate: UInt32) -> Data {
        let clampedDuration = max(1, min(durationSeconds, 10))
        let clampedRate = max(8000, min(sampleRate, 48_000))
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = clampedRate * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign = numChannels * (bitsPerSample / 8)
        let dataSize = byteRate * UInt32(clampedDuration)
        let riffChunkSize: UInt32 = 36 + dataSize

        var data = Data(capacity: Int(44 + dataSize))
        func appendLE<T: FixedWidthInteger>(_ value: T) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        data.append(contentsOf: "RIFF".utf8)
        appendLE(riffChunkSize)
        data.append(contentsOf: "WAVE".utf8)

        data.append(contentsOf: "fmt ".utf8)
        appendLE(UInt32(16))  // PCM subchunk size
        appendLE(UInt16(1))  // AudioFormat = 1 (PCM)
        appendLE(numChannels)
        appendLE(clampedRate)
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)

        data.append(contentsOf: "data".utf8)
        appendLE(dataSize)
        data.append(Data(count: Int(dataSize)))

        return data
    }
}

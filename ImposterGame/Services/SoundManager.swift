import AVFoundation
import Foundation

enum GameSound: CaseIterable {
    case tap
    case revealCrew
    case revealImposter
    case hide
    case tick
    case timerEnd
    case vote
    case crewWin
    case imposterWin
}

/// Zero-asset procedural sound engine using in-memory PCM WAV buffers.
/// Respects the iOS hardware mute switch via `.ambient` audio session category.
@MainActor
final class SoundManager {
    static let shared = SoundManager()
    var isEnabled: Bool = true

    private var cachedData: [GameSound: Data] = [:]
    private var activePlayers: [AVAudioPlayer] = []

    private init() {
        configureSession()
        preloadSounds()
    }

    private func configureSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }

    func play(_ sound: GameSound) {
        guard isEnabled else { return }
        guard let data = cachedData[sound] else { return }

        do {
            let player = try AVAudioPlayer(data: data)
            player.volume = volume(for: sound)
            player.prepareToPlay()
            player.play()
            activePlayers.removeAll { !$0.isPlaying }
            activePlayers.append(player)
        } catch {
            // Silently ignore audio playback errors on constrained devices.
        }
    }

    private func volume(for sound: GameSound) -> Float {
        switch sound {
        case .tap, .tick:
            return 0.25
        case .hide, .vote:
            return 0.35
        case .revealCrew, .revealImposter, .timerEnd, .crewWin, .imposterWin:
            return 0.45
        }
    }

    private func preloadSounds() {
        cachedData[.tap] = synthesizeToneSequence([(660, 0.045, 0.7)])
        cachedData[.hide] = synthesizeToneSequence([(520, 0.05, 0.6), (390, 0.06, 0.5)])
        cachedData[.revealCrew] = synthesizeToneSequence([(523.25, 0.08, 0.6), (659.25, 0.11, 0.7)])
        cachedData[.revealImposter] = synthesizeToneSequence([(277.18, 0.10, 0.75), (220.0, 0.18, 0.8)])
        cachedData[.tick] = synthesizeToneSequence([(880, 0.03, 0.45)])
        cachedData[.timerEnd] = synthesizeToneSequence([(587.33, 0.12, 0.7), (587.33, 0.12, 0.7), (440.0, 0.24, 0.75)])
        cachedData[.vote] = synthesizeToneSequence([(493.88, 0.06, 0.6), (739.99, 0.09, 0.65)])
        cachedData[.crewWin] = synthesizeToneSequence([(523.25, 0.10, 0.65), (659.25, 0.10, 0.7), (783.99, 0.12, 0.75), (1046.50, 0.24, 0.8)])
        cachedData[.imposterWin] = synthesizeToneSequence([(392.0, 0.12, 0.7), (369.99, 0.12, 0.7), (311.13, 0.14, 0.75), (261.63, 0.28, 0.8)])
    }

    /// Generates a 16-bit mono PCM WAV buffer from a sequence of (frequencyHz, durationSeconds, amplitude).
    private func synthesizeToneSequence(_ notes: [(Double, Double, Double)]) -> Data {
        let sampleRate = 22_050
        var samples: [Int16] = []

        for (freq, duration, amplitude) in notes {
            let frameCount = max(1, Int(Double(sampleRate) * duration))
            let attackFrames = max(1, Int(Double(sampleRate) * 0.008))
            let releaseFrames = max(1, Int(Double(sampleRate) * 0.025))

            for i in 0..<frameCount {
                let t = Double(i) / Double(sampleRate)
                var env = 1.0
                if i < attackFrames {
                    env = Double(i) / Double(attackFrames)
                } else if i > frameCount - releaseFrames {
                    env = Double(frameCount - i) / Double(releaseFrames)
                }
                // Warm sine + subtle 2nd harmonic for crisp UI chime
                let wave = 0.82 * sin(2.0 * .pi * freq * t) + 0.18 * sin(4.0 * .pi * freq * t)
                let clamped = max(-1.0, min(1.0, wave * env * amplitude))
                samples.append(Int16(clamped * Double(Int16.max)))
            }
        }

        return encodeWAV(samples: samples, sampleRate: UInt32(sampleRate))
    }

    private func encodeWAV(samples: [Int16], sampleRate: UInt32) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate: UInt32 = sampleRate * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign: UInt16 = numChannels * (bitsPerSample / 8)
        let dataSize: UInt32 = UInt32(samples.count * MemoryLayout<Int16>.size)
        let chunkSize: UInt32 = 36 + dataSize

        var data = Data()
        data.append(contentsOf: "RIFF".utf8)
        data.append(littleEndian: chunkSize)
        data.append(contentsOf: "WAVE".utf8)
        data.append(contentsOf: "fmt ".utf8)
        data.append(littleEndian: UInt32(16))
        data.append(littleEndian: UInt16(1))
        data.append(littleEndian: numChannels)
        data.append(littleEndian: sampleRate)
        data.append(littleEndian: byteRate)
        data.append(littleEndian: blockAlign)
        data.append(littleEndian: bitsPerSample)
        data.append(contentsOf: "data".utf8)
        data.append(littleEndian: dataSize)

        samples.withUnsafeBufferPointer { buffer in
            if let base = buffer.baseAddress {
                data.append(UnsafeBufferPointer(start: base, count: buffer.count))
            }
        }

        return data
    }
}

private extension Data {
    mutating func append<T: FixedWidthInteger>(littleEndian value: T) {
        var le = value.littleEndian
        Swift.withUnsafeBytes(of: &le) { bytes in
            append(contentsOf: bytes)
        }
    }
}

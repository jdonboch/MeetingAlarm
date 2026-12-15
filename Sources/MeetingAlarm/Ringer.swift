import AVFoundation

/// Plays a synthesized telephone-style ring ("brrring-brrring ... brrring-brrring"),
/// either a set number of times or until stopped.
final class Ringer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private lazy var buffer: AVAudioPCMBuffer = Self.makeRingBuffer(format: format)
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var configured = false

    var isRinging: Bool { player.isPlaying }

    /// One ring (two bursts and the pause after them) lasts this long.
    static let ringSeconds = 3

    /// Rings `rings` times, then goes quiet. 0 rings until `stop()`.
    func start(volume: Float, rings: Int) {
        if !configured {
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            configured = true
        }
        player.volume = max(0, min(1, volume))
        guard !player.isPlaying else { return }
        do {
            if !engine.isRunning { try engine.start() }
            if rings > 0 {
                for _ in 0..<rings { player.scheduleBuffer(buffer, at: nil) }
            } else {
                player.scheduleBuffer(buffer, at: nil, options: .loops)
            }
            player.play()
        } catch {
            NSLog("MeetingAlarm: could not start audio: \(error)")
        }
    }

    func stop() {
        player.stop()
        engine.stop()
    }

    /// 3-second pattern: two 0.4s bursts of a 400+450 Hz dual tone with a 20 Hz
    /// "bell clapper" tremolo, then silence.
    private static func makeRingBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let seconds = 3.0
        let frames = AVAudioFrameCount(sr * seconds)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames)!
        buf.frameLength = frames
        let out = buf.floatChannelData![0]
        let bursts: [(Double, Double)] = [(0.0, 0.4), (0.6, 1.0)]
        let fade = 0.01
        for i in 0..<Int(frames) {
            let t = Double(i) / sr
            var env = 0.0
            for (s, e) in bursts where t >= s && t < e {
                env = min(1, (t - s) / fade, (e - t) / fade)
            }
            guard env > 0 else { out[i] = 0; continue }
            let tone = sin(2 * .pi * 400 * t) + sin(2 * .pi * 450 * t)
            let tremolo = 0.65 + 0.35 * sin(2 * .pi * 20 * t)
            out[i] = Float(0.35 * tone * tremolo * env)
        }
        return buf
    }
}

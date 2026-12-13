import AVFoundation

/// Short answer sounds, made in code so they match the app's physical keys: a struck wooden bar,
/// warm and short, never a computer beep (docs/decisions/0050-right-answer-feedback.md).
/// They play in silent mode like the German voice does, and can be turned off in Settings.
@MainActor
final class Sounds {
    static let shared = Sounds()

    /// The Settings key. On unless the learner turned it off.
    static let settingKey = "soundEffects"
    static var isOn: Bool { UserDefaults.standard.object(forKey: settingKey) as? Bool ?? true }

    enum Cue: Hashable {
        /// A typed or built answer was right: two notes, a fifth apart, rising. `step` lifts both
        /// by a semitone per combo step, so a streak climbs.
        case right(step: Int)
        /// A tapped choice was right: one short wooden knock.
        case tick
        /// A wrong answer: a soft, low knock stepping down. Quieter than a right one.
        case miss
    }

    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let format: AVAudioFormat
    private var buffers: [Cue: AVAudioPCMBuffer] = [:]

    private init() {
        // Mono at 44.1 kHz always exists; the fallback only satisfies the type.
        format =
            AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)
            ?? engine.mainMixerNode.outputFormat(forBus: 0)
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { _ in
            MainActor.assumeIsolated { Sounds.shared.restart() }
        }
    }

    func play(_ cue: Cue) {
        guard Self.isOn else { return }
        let cue: Cue = if case .right(let step) = cue { .right(step: min(max(step, 0), 7)) } else { cue }
        guard let buffer = buffer(for: cue), start() else { return }
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying { player.play() }
    }

    // MARK: Engine

    private func start() -> Bool {
        if engine.isRunning { return true }
        // Same session as the German voice: plays in silent mode, dips other audio briefly.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        do {
            try engine.start()
            return true
        } catch {
            return false  // Sound is a bonus; never interrupt learning because of it.
        }
    }

    private func restart() {
        player.stop()
        _ = start()
    }

    // MARK: Synthesis

    private func buffer(for cue: Cue) -> AVAudioPCMBuffer? {
        if let cached = buffers[cue] { return cached }
        let notes: [(start: Double, frequency: Double, length: Double)] =
            switch cue {
            case .right(let step):
                [(0, 784 * pow(2, Double(step) / 12), 0.22), (0.075, 1_175 * pow(2, Double(step) / 12), 0.3)]
            case .tick:
                [(0, 1_046, 0.12)]
            case .miss:
                [(0, 330, 0.16), (0.09, 247, 0.22)]
            }
        let duration = notes.map { $0.start + $0.length }.max() ?? 0
        let frames = AVAudioFrameCount(duration * format.sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
            let samples = buffer.floatChannelData?[0]
        else { return nil }
        buffer.frameLength = frames
        for index in 0..<Int(frames) { samples[index] = 0 }
        for note in notes {
            Self.strike(
                into: samples, frames: Int(frames), rate: format.sampleRate, note: note,
                level: cue == .miss ? 0.16 : 0.22)
        }
        buffers[cue] = buffer
        return buffer
    }

    /// One wooden bar: a fundamental plus the bar's inharmonic overtones (about 4× and 9.2×),
    /// which die away much faster than the fundamental. A 2 ms attack keeps the start from
    /// clicking; the exponential decay is what makes it sound struck rather than beeped.
    private static func strike(
        into samples: UnsafeMutablePointer<Float>, frames: Int, rate: Double,
        note: (start: Double, frequency: Double, length: Double), level: Double
    ) {
        let partials: [(ratio: Double, level: Double, decay: Double)] = [
            (1, 1, 0.075), (3.93, 0.35, 0.025), (9.2, 0.12, 0.01),
        ]
        let first = Int(note.start * rate)
        let count = min(Int(note.length * rate), frames - first)
        guard count > 0 else { return }
        for offset in 0..<count {
            let time = Double(offset) / rate
            let attack = min(time / 0.002, 1)
            var value = 0.0
            for partial in partials {
                value +=
                    partial.level * exp(-time / partial.decay) * sin(2 * .pi * note.frequency * partial.ratio * time)
            }
            samples[first + offset] += Float(level * attack * value)
        }
    }
}

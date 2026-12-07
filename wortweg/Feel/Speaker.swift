import AVFoundation

/// German text-to-speech using the best installed de-DE voice (Premium or Enhanced if downloaded).
@MainActor
final class Speaker {
    static let shared = Speaker()

    private let synthesizer = AVSpeechSynthesizer()
    private lazy var voice: AVSpeechSynthesisVoice? =
        AVSpeechSynthesisVoice.speechVoices()
        .filter { $0.language == "de-DE" }
        .max { $0.quality.rawValue < $1.quality.rawValue }
        ?? AVSpeechSynthesisVoice(language: "de-DE")

    private init() {
        // Spoken German keeps playing in silent mode; sound effects (later) respect the switch.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
    }

    /// How good the German voice in use is (0044). Basic means no Enhanced or Premium voice
    /// is downloaded, which is what makes it sound robotic.
    enum Quality { case basic, enhanced, premium }

    var quality: Quality {
        switch voice?.quality {
        case .premium: .premium
        case .enhanced: .enhanced
        default: .basic
        }
    }

    var voiceName: String { voice?.name ?? "—" }

    /// The learner's voice speed from Settings, applied to everything but dictation (0032).
    var baseSpeed: Double = 1

    /// `speed` scales the normal pace. Dictation passes its ladder speed (0.75, 1 or 1.15, 0026)
    /// with `ladder` true, so the setting does not stack on top of the ladder.
    func say(_ text: String, speed: Double = 1, ladder: Bool = false) {
        let speed = ladder ? speed : speed * baseSpeed
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9 * Float(speed)
        synthesizer.speak(utterance)
    }

    /// Several lines one after another, e.g. a unit's dialogue, with a short pause between.
    func sayAll(_ lines: [String]) {
        synthesizer.stopSpeaking(at: .immediate)
        for line in lines {
            let utterance = AVSpeechUtterance(string: line)
            utterance.voice = voice
            utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9 * Float(baseSpeed)
            utterance.postUtteranceDelay = 0.4
            synthesizer.speak(utterance)
        }
    }
}

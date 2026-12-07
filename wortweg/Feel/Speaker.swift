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

    /// `speed` scales the normal pace; dictation uses 0.75, 1 or 1.15 (0026).
    func say(_ text: String, speed: Double = 1) {
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.9 * Float(speed)
        synthesizer.speak(utterance)
    }
}

import CoreHaptics

/// Custom Core Haptics patterns from the haptics catalogue in docs/design-system.md.
/// Silent on hardware without haptics (simulator, some iPads).
@MainActor
final class Haptics {
    static let shared = Haptics()

    private var engine: CHHapticEngine?

    private init() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        engine = try? CHHapticEngine()
        engine?.playsHapticsOnly = true
        engine?.resetHandler = { [weak self] in
            Task { @MainActor in try? self?.engine?.start() }
        }
        try? engine?.start()
    }

    /// One crisp tick.
    func correct() {
        play([tick(at: 0, intensity: 0.8, sharpness: 0.9)])
    }

    /// A typed or built answer was right: two taps, the second stronger, like the rising
    /// two-note sound that goes with it (0050).
    func right() {
        play([tick(at: 0, intensity: 0.6, sharpness: 0.6), tick(at: 0.075, intensity: 1, sharpness: 0.9)])
    }

    /// One soft, dull thud. Never a long buzz: mistakes are part of learning.
    func wrong() {
        play([tick(at: 0, intensity: 0.6, sharpness: 0.1)])
    }

    /// Ramping ticks: 2 at combo 3, 3 at combo 5, 4 at combo 10.
    func combo(_ combo: Int) {
        let count = combo >= 10 ? 4 : combo >= 5 ? 3 : 2
        play(
            (0..<count).map { step in
                tick(at: Double(step) * 0.07, intensity: 0.55 + 0.15 * Float(step), sharpness: 0.7)
            })
    }

    /// 100% dictation: each word "locks in" with its own light tick (design-system haptics table).
    func lockIn(words: Int) {
        let count = min(max(words, 1), 12)
        play((0..<count).map { tick(at: Double($0) * 0.06, intensity: 0.5, sharpness: 0.95) })
    }

    /// Short celebration burst for the end of a sprint.
    func celebrate() {
        var events = (0..<3).map { step in
            tick(at: Double(step) * 0.09, intensity: 0.7 + 0.1 * Float(step), sharpness: 0.8)
        }
        events.append(
            CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.5),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.3),
                ],
                relativeTime: 0.3,
                duration: 0.25))
        play(events)
    }

    private func tick(at time: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time)
    }

    private func play(_ events: [CHHapticEvent]) {
        guard let engine else { return }
        do {
            try engine.start()
            let player = try engine.makePlayer(with: CHHapticPattern(events: events, parameters: []))
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            // Haptics are a bonus; never interrupt learning because of them.
        }
    }
}

import SwiftUI

/// What a right answer feels like, by how it was given (docs/decisions/0050-right-answer-feedback.md).
/// The more effort the answer took, the bigger the reward; quick Kilat taps stay light so fast
/// runs stay fast.
@MainActor
enum Cheer {
    enum Effort {
        /// Typed or built: cards, Kalimat, dictation, gap and order drills. Full reward.
        case typed
        /// One tap out of a choice: minimal pairs and meaning choices (0057). Medium.
        case picked
        /// Kilat, where speed is the point. Light.
        case flicked
    }

    /// Plays the haptic and sound for a right answer. `combo` lifts the sound's pitch.
    static func right(_ effort: Effort, combo: Int = 0) {
        switch effort {
        case .typed:
            Haptics.shared.right()
            Sounds.shared.play(.right(step: combo - 1))
        case .picked:
            Haptics.shared.correct()
            Sounds.shared.play(.tick)
        case .flicked:
            Haptics.shared.correct()
        }
    }

    /// The colour of a right answer. Green from the flood set, softened so it reads as a glow.
    static let glow = Color(hex: 0x19C27A)
}

extension View {
    /// A green glow over the whole screen that fades out, each time `trigger` changes.
    func rightGlow(_ trigger: Int) -> some View {
        modifier(RightGlow(trigger: trigger))
    }

    /// A quick pop each time `trigger` changes. Still with Reduce Motion.
    func rightPop(_ trigger: Int, delay: Double = 0) -> some View {
        modifier(RightPop(trigger: trigger, delay: delay))
    }
}

private struct RightGlow: ViewModifier {
    let trigger: Int
    @State private var shown = false

    func body(content: Content) -> some View {
        content.overlay {
            Cheer.glow.opacity(shown ? 0.22 : 0)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .onChange(of: trigger) {
            shown = true
            withAnimation(.easeOut(duration: 0.45)) { shown = false }
        }
    }
}

private struct RightPop: ViewModifier {
    let trigger: Int
    let delay: Double
    @State private var scale = 1.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Plain state animation, not keyframeAnimator: a keyframeAnimator around a focused
    /// TextField rebuilt the field on each pulse and left it invisible for the next question.
    func body(content: Content) -> some View {
        content
            .scaleEffect(scale)
            .onChange(of: trigger) {
                guard !reduceMotion else { return }
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(delay))
                    withAnimation(.snappy(duration: 0.12)) { scale = 1.12 }
                    try? await Task.sleep(for: .seconds(0.12))
                    withAnimation(.bouncy(duration: 0.35)) { scale = 1 }
                }
            }
    }
}

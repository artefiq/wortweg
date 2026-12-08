import SwiftUI
import WortwegCore

/// The reward beat at the end of a sprint: the peak moment, so it gets full colour
/// (docs/design-principles.md, peak-end rule). Continues by itself after a short pause.
struct BeatView: View {
    let xp: Int
    let bestCombo: Int
    let correct: Int
    let total: Int
    /// An extra line, e.g. a fluency pace.
    var note: String? = nil
    /// A new fluency record: Üli is proud.
    var isRecord = false
    /// Moves on to the next sprint by itself. Only the card queue does: a practice the learner
    /// chose (Kilat, Kalimat) ends here until they pick Lanjut or Berhenti.
    var autoContinues = true
    let onContinue: () -> Void
    let onStop: () -> Void

    @State private var shownXP = 0
    @State private var autoProgress: CGFloat = 0
    /// Cleared by the first touch: whoever is reading or reaching for Berhenti is never moved on.
    @State private var autoArmed = false
    @Environment(\.flood) private var flood

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var ground: Color { flood?.ground ?? Palette.ground }
    /// Proud on a record or a clean sprint, happy when most were right.
    private var mood: Mascot.Mood {
        if isRecord || (total > 0 && correct == total) { return .proud }
        return correct * 3 >= total * 2 ? .happy : .idle
    }
    private static let autoContinue: Duration = .milliseconds(3600)

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Spacer()
            Mascot(mood: mood, size: 56)
                .padding(.bottom, Spacing.s)
            Text("+\(shownXP)")
                .font(.display(150))
                .kerning(-6)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(.numericText(value: Double(shownXP)))
                .accessibilityLabel("\(xp) XP")
            Text("XP").font(.label(20))
            Text("Kombo terbaik ×\(bestCombo) · \(correct) dari \(total) benar")
                .font(.label(20))
            if let note {
                Text(note)
                    .font(.displayBold(24))
                    .accessibilityIdentifier("beat.note")
            }
            Spacer()
            GeometryReader { geo in
                Capsule().fill(ink.opacity(0.2))
                    .overlay(alignment: .leading) {
                        Capsule().fill(ink).frame(width: geo.size.width * autoProgress)
                    }
            }
            .frame(height: 8)
            .opacity(autoArmed ? 1 : 0)
            .padding(.bottom, Spacing.xs)
            HStack(spacing: Spacing.s) {
                Button(action: onStop) {
                    Text("Berhenti")
                        .font(.displayBold(18))
                        .frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(KeyButtonStyle.secondary(ground: ground, ink: ink))
                .accessibilityIdentifier("beat.stop")
                Button(action: onContinue) {
                    Text("Lanjut")
                        .font(.displayBold(18))
                        .frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(KeyButtonStyle(face: ink, ink: ground))
                .accessibilityIdentifier("beat.continue")
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .contentShape(.rect)
        // Touch-down stops the countdown before any button's tap-up fires.
        .simultaneousGesture(DragGesture(minimumDistance: 0).onChanged { _ in holdAuto() })
        .task {
            let steps = 20
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(40))
                guard !Task.isCancelled else { return }
                withAnimation(.snappy(duration: 0.12)) { shownXP = xp * step / steps }
            }
        }
        .task {
            guard autoContinues else { return }
            autoArmed = true
            withAnimation(.linear(duration: 3.6)) { autoProgress = 1 }
            try? await Task.sleep(for: Self.autoContinue)
            guard !Task.isCancelled, autoArmed else { return }
            onContinue()
        }
    }

    private func holdAuto() {
        guard autoArmed else { return }
        withAnimation(.easeOut(duration: 0.2)) { autoArmed = false }
    }
}

#Preview {
    BeatView(xp: 124, bestCombo: 5, correct: 7, total: 8, onContinue: {}, onStop: {})
}

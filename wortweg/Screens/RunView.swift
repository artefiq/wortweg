import SwiftUI
import WortwegCore

/// One sprint: the word slams in, tap to see its meaning, answer Bisa or Lagi.
/// Colour stays calm while thinking; only milestones flood (docs/decisions/0020-direction-puls-fokus.md).
struct RunView: View {
    @Binding var sprint: Sprint
    /// Called once per answer, before the sprint moves on, so the review is scheduled and saved.
    let onAnswer: (StudyCard, Bool) -> Void
    /// Combo milestone reached; flood from this global point.
    let onMilestone: (CGPoint) -> Void
    /// Sprint over; celebrate from this global point.
    let onFinished: (CGPoint) -> Void
    let onClose: () -> Void

    @State private var revealed = false
    @State private var busy = false
    @State private var shownCombo = 0
    @State private var ghostBump = false
    @State private var shake: CGFloat = 0
    @State private var bisaFrame: CGRect = .zero
    @State private var lagiFrame: CGRect = .zero
    @Environment(\.flood) private var flood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var ground: Color { flood?.ground ?? Palette.ground }

    var body: some View {
        VStack(spacing: Spacing.m) {
            topBar
            if let card = sprint.current {
                cardArea(card)
                    .id(card.id)
                    .transition(.opacity)
            } else {
                Spacer()
            }
            HStack(spacing: Spacing.s) {
                answerButton("Lagi", knewIt: false)
                answerButton("Bisa", knewIt: true)
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .task(id: sprint.current?.id) {
            guard let card = sprint.current else { return }
            Speaker.shared.say(card.spokenHeadword)
        }
    }

    private var topBar: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .black))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(
                KeyButtonStyle.secondary(ground: ground, ink: ink, radius: 22, depth: Spacing.xxs)
            )
            .accessibilityLabel("Tutup")
            Spacer()
            Text("\(sprint.position) / \(sprint.cards.count)")
                .font(.label(16))
                .monospacedDigit()
        }
    }

    private func cardArea(_ card: StudyCard) -> some View {
        Button {
            reveal(card)
        } label: {
            ZStack(alignment: .topTrailing) {
                Text("×\(shownCombo)")
                    .font(.display(180))
                    .kerning(-8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .opacity(shownCombo > 0 ? 0.08 : 0)
                    .scaleEffect(ghostBump ? 1.25 : 1, anchor: .topTrailing)
                    .offset(x: Spacing.xs)
                    .accessibilityHidden(true)
                GeometryReader { geo in
                    VStack(alignment: .leading, spacing: Spacing.s) {
                        if let article = card.article {
                            Text(article.rawValue)
                                .font(.displayBold(24))
                                .foregroundStyle(flood == nil ? Palette.article(article) : ink)
                        }
                        SlamText(
                            text: card.word,
                            size: Fit.displaySize(for: card.word, width: geo.size.width, max: 96)
                        )
                        .foregroundStyle(flood == nil ? Palette.article(card.article) : ink)
                        .modifier(Shake(travel: shake))
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text(card.gloss).font(.label(28))
                            if let plural = card.spokenPlural {
                                Text("jamak: \(plural)").font(.label(15)).opacity(0.7)
                            }
                            Text(card.sentenceDE).font(.label(20)).padding(.top, Spacing.xs)
                            Text(card.sentenceID).font(.label(17)).opacity(0.7)
                        }
                        .opacity(revealed ? 1 : 0)
                        .offset(y: revealed ? 0 : Spacing.s)
                        .accessibilityHidden(!revealed)
                        Text("Ketuk untuk lihat arti")
                            .font(.label(15))
                            .opacity(revealed ? 0 : 0.7)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("run.card")
        .accessibilityHint("Ketuk untuk lihat arti")
    }

    private func answerButton(_ title: String, knewIt: Bool) -> some View {
        Button {
            answer(knewIt: knewIt)
        } label: {
            Text(title)
                .font(.displayBold(24))
                .frame(maxWidth: .infinity, minHeight: 88)
        }
        .buttonStyle(
            knewIt
                ? KeyButtonStyle(face: ink, ink: ground, releaseClick: false)
                : .secondary(ground: ground, ink: ink, releaseClick: false)
        )
        .disabled(busy)
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: { frame in
            if knewIt { bisaFrame = frame } else { lagiFrame = frame }
        }
        .accessibilityIdentifier(knewIt ? "answer.bisa" : "answer.lagi")
    }

    private func answer(knewIt: Bool) {
        guard !busy else { return }
        busy = true
        var next = sprint
        guard let card = next.current, let outcome = next.answer(knewIt: knewIt) else { return }
        onAnswer(card, knewIt)
        let origin = CGPoint(
            x: (knewIt ? bisaFrame : lagiFrame).midX,
            y: (knewIt ? bisaFrame : lagiFrame).midY)

        if !revealed { reveal(card) }
        let pause: Duration
        switch outcome {
        case .correct(let combo, _, let floods):
            if floods {
                Haptics.shared.combo(combo)
                onMilestone(origin)
                pause = .milliseconds(1100)
            } else {
                Haptics.shared.correct()
                pause = .milliseconds(650)
            }
        case .again:
            Haptics.shared.wrong()
            withAnimation(reduceMotion ? nil : .linear(duration: 0.4)) { shake += 1 }
            pause = .milliseconds(1100)
        }
        shownCombo = next.combo
        withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { ghostBump = true }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.2)) { ghostBump = false }

        Task {
            try? await Task.sleep(for: pause)
            revealed = false
            if next.isFinished {
                Haptics.shared.celebrate()
                sprint = next
                onFinished(origin)
            } else {
                withAnimation(.easeOut(duration: 0.2)) { sprint = next }
            }
            busy = false
        }
    }
}

extension RunView {
    /// Shows the meaning and example, and reads the German sentence aloud.
    fileprivate func reveal(_ card: StudyCard) {
        guard !revealed else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { revealed = true }
        Speaker.shared.say(card.sentenceDE)
    }
}

/// Letters drop in one after another with a bouncy spring.
struct SlamText: View {
    let text: String
    let size: CGFloat

    @State private var landed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(text.enumerated()), id: \.offset) { index, letter in
                Text(String(letter))
                    .offset(y: landed ? 0 : 60)
                    .scaleEffect(landed ? 1 : 0.6)
                    .opacity(landed ? 1 : 0)
                    .animation(
                        reduceMotion
                            ? nil : .spring(response: 0.42, dampingFraction: 0.55).delay(Double(index) * 0.045),
                        value: landed)
            }
        }
        .font(.display(size))
        .kerning(-1)
        .lineLimit(1)
        .fixedSize()
        .onAppear { landed = true }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

#Preview {
    @Previewable @State var sprint = Sprint(cards: SampleDeck.a1)
    RunView(sprint: $sprint, onAnswer: { _, _ in }, onMilestone: { _ in }, onFinished: { _ in }, onClose: {})
}

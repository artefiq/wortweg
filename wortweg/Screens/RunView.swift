import SwiftUI
import WortwegCore

/// One sprint. Each card is answered in the mode its review phase calls for (0023):
/// new cards are seen, heard and typed; 10-minute checks are revealed and answered Bisa / Lagi;
/// day reviews show the Indonesian and you type the German.
/// Colour stays calm while thinking; only milestones flood (docs/decisions/0020-direction-puls-fokus.md).
struct RunView: View {
    @Binding var sprint: Sprint
    /// The mode for a card right now. Read before the card is graded; frozen afterwards.
    let mode: (StudyCard) -> AnswerMode
    /// Called once per answer, before the sprint moves on, so the review is scheduled and saved.
    let onAnswer: (StudyCard, Rating) -> Void
    /// Seconds the answered card counts toward today's form strand (0025).
    var onStudied: (TimeInterval) -> Void = { _ in }
    /// Combo milestone reached; flood from this global point.
    let onMilestone: (CGPoint) -> Void
    /// Sprint over; celebrate from this global point.
    let onFinished: (CGPoint) -> Void
    let onClose: () -> Void

    @State private var revealed = false
    @State private var shownCombo = 0
    @State private var ghostBump = false
    @State private var shake: CGFloat = 0
    @State private var bisaFrame: CGRect = .zero
    @State private var lagiFrame: CGRect = .zero
    @State private var fieldFrame: CGRect = .zero
    /// Recognise cards follow the finger; past the threshold a release answers (0024).
    @State private var dragX: CGFloat = 0

    @State private var typed = ""
    @State private var check: AnswerCheck?
    @State private var hidesWord = false
    @FocusState private var fieldFocused: Bool

    /// The graded sprint, waiting to be shown. Non-nil between an answer and the next card.
    @State private var pending: Sprint?
    @State private var pendingOrigin: CGPoint = .zero
    @State private var frozenMode: AnswerMode?
    @State private var autoAdvance: Task<Void, Never>?
    /// When the current card appeared, to time it for the strand bars.
    @State private var cardShownAt = Date.now

    @Environment(\.flood) private var flood
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var ground: Color { flood?.ground ?? Palette.ground }

    private func currentMode(_ card: StudyCard) -> AnswerMode { frozenMode ?? mode(card) }

    var body: some View {
        let card = sprint.current
        let cardMode = card.map(currentMode)
        VStack(spacing: Spacing.m) {
            topBar
            if let card, let cardMode {
                CardFace(
                    card: card, mode: cardMode, revealed: revealed, check: check, hidesWord: hidesWord,
                    combo: shownCombo, ghostBump: ghostBump, onReveal: { reveal(card) },
                    onReplay: { Speaker.shared.say(card.spokenHeadword) }
                )
                .id("\(card.id)-\(sprint.index)")
                .modifier(
                    SwipeCard(
                        dragX: $dragX, enabled: cardMode == .recognize && pending == nil,
                        onSwipe: { direction, origin in swiped(card, direction, at: origin) })
                )
                .transition(.opacity)
            } else {
                Spacer()
            }
            if cardMode == .encode || cardMode == .produce, let card, let cardMode {
                AnswerBar(
                    text: $typed, focused: $fieldFocused, check: check,
                    placeholder: placeholder(card, cardMode), onSubmit: submit
                )
                .modifier(Shake(travel: shake))
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .global)
                } action: {
                    fieldFrame = $0
                }
            } else {
                HStack(spacing: Spacing.s) {
                    answerButton("Lagi", knewIt: false)
                    answerButton("Bisa", knewIt: true)
                }
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .onChange(of: typed) { _, new in
            if !new.isEmpty, cardMode == .encode, !hidesWord, check == nil {
                withAnimation(.easeOut(duration: 0.25)) { hidesWord = true }
            }
        }
        .task(id: sprint.index) {
            cardShownAt = .now
            guard let card, let cardMode else { return }
            fieldFocused = cardMode != .recognize
            if cardMode != .produce { Speaker.shared.say(card.spokenHeadword) }
        }
    }

    private var topBar: some View {
        HStack {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .black))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(KeyButtonStyle.secondary(ground: ground, ink: ink, radius: 22, depth: Spacing.xxs))
            .accessibilityLabel("Tutup")
            Spacer()
            Text("\(sprint.position) / \(sprint.cards.count)")
                .font(.label(16))
                .monospacedDigit()
        }
    }

    private func placeholder(_ card: StudyCard, _ mode: AnswerMode) -> String {
        switch mode {
        case .encode: "Ketik di sini"
        default: card.article == nil ? "Kata Jerman" : "Artikel + kata"
        }
    }

    private func answerButton(_ title: String, knewIt: Bool) -> some View {
        Button {
            guard let card = sprint.current, pending == nil else { return }
            let frame = knewIt ? bisaFrame : lagiFrame
            if !revealed { reveal(card) }
            grade(card, rating: knewIt ? .good : .again, from: CGPoint(x: frame.midX, y: frame.midY))
            scheduleAdvance(after: knewIt ? nil : .milliseconds(1100))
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
        .disabled(pending != nil)
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: { frame in
            if knewIt { bisaFrame = frame } else { lagiFrame = frame }
        }
        .accessibilityIdentifier(knewIt ? "answer.bisa" : "answer.lagi")
    }

    /// Return or the Cek key: check the answer; on a second press, move on.
    private func submit() {
        fieldFocused = true
        guard pending == nil else { return advance() }
        guard let card = sprint.current, !typed.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        let result = AnswerChecker.check(typed, against: card)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            check = result
            hidesWord = false
        }
        Speaker.shared.say(card.spokenHeadword)
        grade(card, rating: result.verdict.rating, from: CGPoint(x: fieldFrame.midX, y: fieldFrame.midY))
        // Clean answers move on by themselves; anything flagged waits for Return so it can be read.
        if result.verdict.rating == .good { scheduleAdvance(after: nil) }
    }

    /// Scores the answer, saves the review and plays the feedback. The card stays on screen.
    private func grade(_ card: StudyCard, rating: Rating, from origin: CGPoint) {
        frozenMode = currentMode(card)
        var next = sprint
        guard let outcome = next.answer(knewIt: rating != .again) else { return }
        onAnswer(card, rating)
        onStudied(StrandTime.cardSeconds(shownAt: cardShownAt, answeredAt: .now))
        pending = next
        pendingOrigin = origin

        switch outcome {
        case .correct(let combo, _, let floods):
            if floods {
                Haptics.shared.combo(combo)
                onMilestone(origin)
            } else {
                Haptics.shared.correct()
            }
        case .again:
            Haptics.shared.wrong()
            withAnimation(reduceMotion ? nil : .linear(duration: 0.4)) { shake += 1 }
        }
        shownCombo = next.combo
        withAnimation(.spring(response: 0.18, dampingFraction: 0.5)) { ghostBump = true }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7).delay(0.2)) { ghostBump = false }
    }

    /// Moves on after a pause; `nil` picks the pause from the outcome (longer for milestones).
    private func scheduleAdvance(after pause: Duration?) {
        let milestone = pending.map { $0.combo > 0 && Reward.isFloodMilestone($0.combo) } ?? false
        let wait = pause ?? .milliseconds(milestone ? 1100 : 650)
        autoAdvance?.cancel()
        autoAdvance = Task {
            try? await Task.sleep(for: wait)
            guard !Task.isCancelled else { return }
            advance()
        }
    }

    private func advance() {
        autoAdvance?.cancel()
        guard let next = pending else { return }
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { dragX = 0 }
        pending = nil
        frozenMode = nil
        revealed = false
        check = nil
        typed = ""
        hidesWord = false
        if next.isFinished {
            fieldFocused = false
            Haptics.shared.celebrate()
            sprint = next
            onFinished(pendingOrigin)
        } else {
            withAnimation(.easeOut(duration: 0.2)) { sprint = next }
        }
    }

    /// A recognition card was thrown. Bisa flies off; Lagi on an unrevealed card springs back
    /// open first, because the point of a miss is to see the answer.
    private func swiped(_ card: StudyCard, _ direction: Swipe.Direction, at origin: CGPoint) {
        guard pending == nil else { return }
        if direction == .left && !revealed {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { dragX = 0 }
            reveal(card)
            grade(card, rating: .again, from: origin)
            scheduleAdvance(after: .milliseconds(1100))
            return
        }
        withAnimation(.easeIn(duration: 0.2)) { dragX = direction == .right ? 640 : -640 }
        grade(card, rating: direction.rating, from: origin)
        scheduleAdvance(after: .milliseconds(220))
    }

    /// Shows the meaning and example, and reads the German sentence aloud.
    private func reveal(_ card: StudyCard) {
        guard !revealed else { return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { revealed = true }
        Speaker.shared.say(card.sentenceDE)
    }
}

#Preview {
    @Previewable @State var sprint = Sprint(cards: SampleDeck.a1)
    RunView(
        sprint: $sprint, mode: { _ in .produce }, onAnswer: { _, _ in }, onMilestone: { _ in },
        onFinished: { _ in }, onClose: {})
}

import SwiftUI
import WortwegCore

/// What a run practises. Decides the time cap per item and where its time is counted.
enum RunKind: Equatable {
    /// Cards, dictation and minimal pairs: the form strand.
    case cards
    /// Writing sentences from Indonesian: the output strand (0029).
    case output
    /// Known words, fast: the fluency strand (0030).
    case fluency

    /// The name on the Live Activity.
    var title: String {
        switch self {
        case .cards: String(localized: "Kartu")
        case .output: String(localized: "Kalimat")
        case .fluency: String(localized: "Kilat")
        }
    }

    var strand: Strand {
        switch self {
        case .cards: .form
        case .output: .output
        case .fluency: .fluency
        }
    }
}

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
    /// Speed on the dictation ladder, and where a checked dictation is saved (0026).
    var dictationSpeed: DictationSpeed = .slow
    var onDictated: (StudyCard, Dictation.Result) -> Void = { _, _ in }
    /// Which practice this run is: cards (form), output sentences or fluency (0029, 0030).
    var kind: RunKind = .cards
    /// The minimal-pair question behind the sprint's pair slot, and where its answer goes (0028).
    var pair: PairQuestion? = nil
    var onPaired: (PairQuestion, Bool) -> Void = { _, _ in }
    /// An output sentence marked below the pass line that the learner says is also right.
    var onAccepted: (StudyCard) -> Void = { _ in }
    /// Combo milestone reached; flood from this global point.
    let onMilestone: (CGPoint) -> Void
    /// Sprint over; celebrate from this global point.
    let onFinished: (CGPoint) -> Void
    let onClose: () -> Void

    @State private var revealed = false
    @State private var shownCombo = 0
    @State private var ghostBump = false
    @State private var shake: CGFloat = 0
    /// Counts right typed answers; each change glows the screen and pops the answer (0050).
    @State private var rightPulse = 0
    @State private var bisaFrame: CGRect = .zero
    @State private var lagiFrame: CGRect = .zero
    @State private var fieldFrame: CGRect = .zero
    /// Recognise cards follow the finger; past the threshold a release answers (0024).
    @State private var dragX: CGFloat = 0

    @State private var typed = ""
    @State private var check: AnswerCheck?
    @State private var dictation: Dictation.Result?
    /// The word tapped on a minimal-pair item.
    @State private var chosen: Int?
    /// The learner accepted their own output sentence.
    @State private var accepted = false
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
                    onReplay: { speak(card, cardMode) }, dictation: dictation, speed: dictationSpeed,
                    pair: pair, chosen: chosen, accepted: accepted, onAccept: { acceptAnyway(card) }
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
            if let pair, let card, card.isPairSlot {
                HStack(spacing: Spacing.s) {
                    pairButton(pair, 0)
                    pairButton(pair, 1)
                }
            } else if let card, let cardMode, cardMode != .recognize {
                AnswerBar(
                    text: $typed, focused: $fieldFocused, check: feedback,
                    placeholder: placeholder(card, cardMode), onSubmit: submit
                )
                .modifier(Shake(travel: shake))
                .rightPop(rightPulse)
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
        .rightGlow(rightPulse)
        .onChange(of: typed) { _, new in
            if !new.isEmpty, cardMode == .encode, !hidesWord, check == nil {
                withAnimation(.easeOut(duration: 0.25)) { hidesWord = true }
            }
        }
        .task(id: sprint.index) {
            cardShownAt = .now
            guard let card, let cardMode else { return }
            fieldFocused = cardMode != .recognize
            // Produce, output and gaps would hear their own answer, so they stay quiet until checked.
            if ![.produce, .translate, .cloze].contains(cardMode) { speak(card, cardMode) }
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

    private var feedback: AnswerBar.Feedback? {
        if accepted {
            return AnswerBar.Feedback(
                message: String(localized: "Diterima · jawabanmu juga benar"), isRight: true, strikesAnswer: false)
        }
        return dictation.map(AnswerBar.feedback(for:)) ?? check.map(AnswerBar.feedback(for:))
    }

    /// The word, or for a dictation the whole sentence at the ladder's speed, or the pair's word.
    private func speak(_ card: StudyCard, _ mode: AnswerMode) {
        switch mode {
        case .dictate: Speaker.shared.say(card.sentenceDE, speed: dictationSpeed.rawValue, ladder: true)
        case .translate: Speaker.shared.say(card.sentenceDE)
        case .discriminate: if let pair { Speaker.shared.say(pair.played) }
        default: Speaker.shared.say(card.spokenHeadword)
        }
    }

    private func placeholder(_ card: StudyCard, _ mode: AnswerMode) -> String {
        switch mode {
        case .encode: String(localized: "Ketik di sini")
        case .cloze: String(localized: "Kata yang hilang")
        case .dictate, .translate: String(localized: "Tulis kalimatnya")
        default: card.article == nil ? String(localized: "Kata Jerman") : String(localized: "Artikel + kata")
        }
    }

    private func answerButton(_ title: String, knewIt: Bool) -> some View {
        Button {
            // Kilat: a tap during the pause skips it, so the pace is the learner's, not the app's (0030).
            if pending != nil, kind == .fluency { return advance() }
            guard let card = sprint.current, pending == nil else { return }
            let frame = knewIt ? bisaFrame : lagiFrame
            if !revealed && !(kind == .fluency && knewIt) { reveal(card) }
            grade(card, rating: knewIt ? .good : .again, from: CGPoint(x: frame.midX, y: frame.midY))
            scheduleAdvance(after: knewIt ? (kind == .fluency ? .milliseconds(250) : nil) : .milliseconds(1100))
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
        .disabled(pending != nil && kind != .fluency)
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
        if currentMode(card) == .dictate || currentMode(card) == .translate { return submitSentence(card) }
        let isGap = currentMode(card) == .cloze
        let result = isGap ? AnswerChecker.checkWord(typed, against: card) : AnswerChecker.check(typed, against: card)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            check = result
            hidesWord = false
        }
        Speaker.shared.say(isGap ? card.sentenceDE : card.spokenHeadword)
        grade(card, rating: result.verdict.rating, from: CGPoint(x: fieldFrame.midX, y: fieldFrame.midY))
        // Clean answers move on by themselves; anything flagged waits for Return so it can be read.
        if result.verdict.rating == .good { scheduleAdvance(after: nil) }
    }

    /// Marks a dictation or an output sentence word by word. 90% or better counts as known;
    /// anything else comes back once at the end of the sprint. A perfect one locks in word by
    /// word and moves on by itself. Output plays the German sentence once it is checked.
    private func submitSentence(_ card: StudyCard) {
        let result = Dictation.check(typed, against: card.sentenceDE)
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { dictation = result }
        onDictated(card, result)
        if currentMode(card) == .translate { Speaker.shared.say(card.sentenceDE) }
        let knewIt = result.score >= DictationSpeed.passScore
        grade(card, rating: knewIt ? .good : .again, from: CGPoint(x: fieldFrame.midX, y: fieldFrame.midY), logs: false)
        if result.isPerfect {
            Haptics.shared.lockIn(words: result.marks.count)
            scheduleAdvance(after: .milliseconds(1400))
        }
    }

    /// Scores the answer, saves the review and plays the feedback. The card stays on screen.
    /// `logs` is false for dictation, which is saved separately and does not reschedule the card.
    private func grade(_ card: StudyCard, rating: Rating, from origin: CGPoint, logs: Bool = true) {
        let mode = currentMode(card)
        frozenMode = mode
        var next = sprint
        guard let outcome = next.answer(knewIt: rating != .again, requeues: mode != .discriminate) else { return }
        if logs { onAnswer(card, rating) }
        let cap: TimeInterval =
            switch mode {
            case .dictate: StrandTime.dictationCap
            case .translate: OutputPractice.sentenceCap
            default: kind == .fluency ? FluencyPractice.cardCap : StrandTime.cardCap
            }
        onStudied(StrandTime.cardSeconds(shownAt: cardShownAt, answeredAt: .now, cap: cap))
        pending = next
        pendingOrigin = origin

        switch outcome {
        case .correct(let combo, _, let floods):
            let effort: Cheer.Effort =
                switch mode {
                case .recognize: .flicked
                case .discriminate: .picked
                case .encode, .produce, .dictate, .translate, .cloze: .typed
                }
            if floods {
                Haptics.shared.combo(combo)
                if effort != .flicked { Sounds.shared.play(.right(step: combo - 1)) }
                onMilestone(origin)
            } else {
                Cheer.right(effort, combo: combo)
                if effort == .typed { rightPulse += 1 }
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
        dictation = nil
        chosen = nil
        accepted = false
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

    /// One of the two words of a minimal pair. A miss plays the right word again and does not
    /// come back: the second try would only test memory of the first (0028).
    private func pairButton(_ question: PairQuestion, _ index: Int) -> some View {
        let word = question.pair.words[index]
        let answered = chosen != nil
        let isTarget = question.target == index
        return Button {
            guard let card = sprint.current, pending == nil, chosen == nil else { return }
            let correct = question.isCorrect(index)
            withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { chosen = index }
            onPaired(question, correct)
            let frame = index == 0 ? lagiFrame : bisaFrame
            grade(card, rating: correct ? .good : .again, from: CGPoint(x: frame.midX, y: frame.midY), logs: false)
            if !correct { Speaker.shared.say(question.played) }
            scheduleAdvance(after: correct ? .milliseconds(1200) : .milliseconds(1600))
        } label: {
            Text(word)
                .font(.displayBold(28))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, Spacing.xs)
                .frame(maxWidth: .infinity, minHeight: 88)
        }
        .buttonStyle(
            answered && isTarget
                ? KeyButtonStyle(face: ink, ink: ground, releaseClick: false)
                : .secondary(ground: ground, ink: ink, releaseClick: false)
        )
        .opacity(answered && !isTarget ? 0.4 : 1)
        .disabled(pending != nil)
        .onGeometryChange(for: CGRect.self) {
            $0.frame(in: .global)
        } action: { frame in
            if index == 0 { lagiFrame = frame } else { bisaFrame = frame }
        }
        .accessibilityIdentifier("pair.\(index)")
    }

    /// "Jawabanku juga benar": an output sentence can be right in more than one way, and the
    /// learner is the judge of that (0029). Regrades the answer as known.
    private func acceptAnyway(_ card: StudyCard) {
        guard pending != nil, !accepted, let result = dictation, result.score < DictationSpeed.passScore else { return }
        var next = sprint
        next.answer(knewIt: true)
        pending = next
        shownCombo = next.combo
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { accepted = true }
        onAccepted(card)
        Cheer.right(.typed, combo: next.combo)
        rightPulse += 1
        scheduleAdvance(after: nil)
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

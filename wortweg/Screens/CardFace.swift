import SwiftUI
import WortwegCore

/// The top part of a card in each answer mode. The German word is always the largest thing
/// once it is on screen (docs/design-principles.md, "Type does the work").
struct CardFace: View {
    let card: StudyCard
    let mode: AnswerMode
    let revealed: Bool
    let check: AnswerCheck?
    /// Encode mode: the word fades once you start typing, so you type from the sound, not by copying.
    let hidesWord: Bool
    let combo: Int
    let ghostBump: Bool
    let onReplay: () -> Void
    /// Dictation mode: the marked sentence after checking, and the ladder speed (0026).
    var dictation: Dictation.Result? = nil
    var speed: DictationSpeed = .slow
    /// Minimal-pair mode: the question and the word tapped, if any (0028).
    var pair: PairQuestion? = nil
    var chosen: Int? = nil
    /// Output mode: the learner accepted their own sentence, and how to say so (0029).
    var accepted = false
    var onAccept: () -> Void = {}
    /// Produce and gap: the start of the answer, once Petunjuk has shown it (0058).
    var hint: String? = nil

    @Environment(\.flood) private var flood

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var wordColor: Color { flood == nil ? Palette.article(card.article) : ink }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Text("×\(combo)")
                .font(.display(180))
                .kerning(-8)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .opacity(combo > 0 ? 0.08 : 0)
                .scaleEffect(ghostBump ? 1.25 : 1, anchor: .topTrailing)
                .offset(x: Spacing.xs)
                .accessibilityHidden(true)
            GeometryReader { geo in
                VStack(alignment: .leading, spacing: Spacing.s) {
                    Text(instruction)
                        .font(.label(15))
                        .opacity(0.7)
                        .accessibilityIdentifier("card.instruction")
                    switch mode {
                    case .recognize: recognize(width: geo.size.width)
                    case .encode: encode(width: geo.size.width)
                    case .produce: produce(width: geo.size.width)
                    case .dictate: dictate()
                    case .discriminate: discriminate()
                    case .translate: translate()
                    case .cloze: cloze()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .clipped()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("run.card")
    }

    // MARK: Modes

    @ViewBuilder private func recognize(width: CGFloat) -> some View {
        articleLabel
        SlamText(text: card.word, size: Fit.displaySize(for: card.word, width: width, max: 96))
            .foregroundStyle(wordColor)
        meaning(gloss: 28).opacity(revealed ? 1 : 0).offset(y: revealed ? 0 : Spacing.s)
            .accessibilityHidden(!revealed)
    }

    @ViewBuilder private func encode(width: CGFloat) -> some View {
        HStack(spacing: Spacing.s) {
            articleLabel
            replayKey(size: 44)
        }
        SlamText(text: card.word, size: Fit.displaySize(for: card.word, width: width, max: 72))
            .foregroundStyle(wordColor)
            .opacity(hidesWord ? 0.06 : 1)
        meaning(gloss: 22, hidesGerman: hidesWord)
    }

    @ViewBuilder private func produce(width: CGFloat) -> some View {
        if check != nil {
            articleLabel
            SlamText(text: card.word, size: Fit.displaySize(for: card.word, width: width, max: 72))
                .foregroundStyle(wordColor)
            meaning(gloss: 22)
        } else {
            Text(card.gloss)
                .font(.display(44))
                .lineLimit(3)
                .minimumScaleFactor(0.5)
            Text(card.sentenceID)
                .font(.label(20))
                .opacity(0.7)
            hintLine
        }
    }

    @ViewBuilder private var hintLine: some View {
        if let hint {
            Label(hint, systemImage: "lightbulb.fill")
                .font(.displayBold(28))
                .foregroundStyle(wordColor)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(localized: "Petunjuk: \(hint)"))
                .accessibilityIdentifier("card.hint")
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .leading)))
        }
    }

    /// A day review as a gap in the card's own sentence (0052). After checking, the whole
    /// sentence shows with the word in its article colour, and the meaning below.
    @ViewBuilder private func cloze() -> some View {
        if check != nil {
            Text(card.sentenceDE)
                .font(.display(36))
                .kerning(-1)
                .lineLimit(4)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Spacing.xs) {
                articleLabel
                Text(card.word).font(.displayBold(24)).foregroundStyle(wordColor)
            }
            Text(card.gloss).font(.label(22))
            Text(card.sentenceID).font(.label(15)).opacity(0.7)
        } else {
            Text(Cloze.blank(card) ?? card.sentenceDE)
                .font(.display(36))
                .kerning(-1)
                .lineLimit(4)
                .minimumScaleFactor(0.5)
                .fixedSize(horizontal: false, vertical: true)
            Text(card.sentenceID)
                .font(.label(20))
                .opacity(0.7)
            hintLine
        }
    }

    @ViewBuilder private func dictate() -> some View {
        if let dictation {
            DictationMarks(result: dictation)
            if !card.sentenceID.isEmpty {
                Text(card.sentenceID).font(.label(15)).opacity(0.7)
            }
            replayKey(size: 44)
        } else {
            Spacer()
            replayKey(size: 88)
            Spacer()
        }
    }

    @ViewBuilder private func discriminate() -> some View {
        if let pair {
            Spacer()
            if let chosen {
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(chosen == pair.target ? "Benar" : "Yang diputar:")
                        .font(.label(17))
                        .opacity(0.7)
                    Text(pair.played).font(.display(64)).kerning(-1)
                    ForEach(0..<2, id: \.self) { index in
                        Text("\(pair.pair.words[index]) · \(pair.pair.glosses[index])")
                            .font(.label(17))
                            .opacity(index == pair.target ? 1 : 0.6)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("pair.result")
                replayKey(size: 44)
            } else {
                replayKey(size: 88)
            }
            Spacer()
        }
    }

    @ViewBuilder private func translate() -> some View {
        Text(card.sentenceID)
            .font(.display(dictation == nil ? 40 : 24))
            .kerning(-1)
            .lineLimit(4)
            .minimumScaleFactor(0.5)
            .fixedSize(horizontal: false, vertical: true)
        if let dictation {
            DictationMarks(result: dictation)
            HStack(spacing: Spacing.s) {
                replayKey(size: 44)
                if dictation.score < DictationSpeed.passScore && !accepted {
                    Button(action: onAccept) {
                        Text("Jawabanku juga benar")
                            .font(.displayBold(15))
                            .padding(.horizontal, Spacing.s)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(
                        KeyButtonStyle.secondary(
                            ground: flood?.ground ?? Palette.ground, ink: ink, radius: 22, depth: Spacing.xxs)
                    )
                    .accessibilityIdentifier("output.accept")
                }
            }
        }
    }

    // MARK: Parts

    /// What to do on this card, always in the same words for the same kind of card, at the top,
    /// so a glance says what is asked (0055).
    private var instruction: String {
        switch mode {
        case .encode: String(localized: "Dengarkan, lalu ketik katanya")
        case .recognize: String(localized: "Pilih artinya")
        case .produce:
            card.article == nil
                ? String(localized: "Tulis bahasa Jermannya")
                : String(localized: "Tulis bahasa Jermannya, pakai der/die/das")
        case .cloze: String(localized: "Isi kata yang hilang")
        case .dictate: String(localized: "Dengarkan, lalu tulis kalimatnya · \(speed.label)")
        case .discriminate:
            pair.map { String(localized: "Kamu dengar yang mana? · \($0.pair.contrast)") }
                ?? String(localized: "Kamu dengar yang mana?")
        case .translate: String(localized: "Tulis kalimat ini dalam bahasa Jerman")
        }
    }

    private func replayKey(size: CGFloat) -> some View {
        Button(action: onReplay) {
            Image(systemName: "speaker.wave.2.fill")
                .font(.system(size: size * 0.4, weight: .black))
                .frame(width: size, height: size)
        }
        .buttonStyle(
            KeyButtonStyle.secondary(
                ground: flood?.ground ?? Palette.ground, ink: ink, radius: size / 2,
                depth: size > 44 ? Spacing.xs : Spacing.xxs)
        )
        .accessibilityLabel("Dengar lagi")
        .accessibilityIdentifier("card.replay")
    }

    @ViewBuilder private var articleLabel: some View {
        if let article = card.article {
            Text(article.rawValue)
                .font(.displayBold(24))
                .foregroundStyle(flood == nil ? Palette.article(article) : ink)
        }
    }

    /// Gloss, plural and example. `hidesGerman` fades the German parts so they cannot be copied.
    private func meaning(gloss size: CGFloat, hidesGerman: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text(card.gloss).font(.label(size))
            Group {
                if let plural = card.spokenPlural {
                    Text("jamak: \(plural)").font(.label(15)).opacity(0.7)
                }
                Text(card.sentenceDE).font(.label(18)).padding(.top, Spacing.xxs)
            }
            .opacity(hidesGerman ? 0.06 : 1)
            Text(card.sentenceID).font(.label(15)).opacity(0.7)
        }
    }
}

/// A checked dictation as one flowing sentence. Right words recede; mistakes stay at full
/// strength and underlined, with what was typed struck through beside them, so the eye lands
/// on what to fix. Calm ink only: colour is for milestones (0020).
struct DictationMarks: View {
    let result: Dictation.Result
    @Environment(\.flood) private var flood

    var body: some View {
        Text(attributed)
            .font(.label(26))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(spoken)
            .accessibilityIdentifier("dictation.marks")
    }

    private var attributed: AttributedString {
        var out = AttributedString()
        for (i, mark) in result.marks.enumerated() {
            if i > 0 { out += AttributedString(" ") }
            switch mark.kind {
            case .correct:
                out += piece(mark.expected, faded: true)
            case .miscased, .missing:
                out += piece(mark.expected, underline: true)
            case .wrong:
                out += piece(mark.typed, faded: true, strike: true)
                out += AttributedString(" ")
                out += piece(mark.expected, underline: true)
            case .extra:
                out += piece(mark.typed, faded: true, strike: true)
            }
        }
        return out
    }

    private func piece(_ word: String?, faded: Bool = false, underline: Bool = false, strike: Bool = false)
        -> AttributedString
    {
        var text = AttributedString(word ?? "")
        if faded { text.foregroundColor = (flood?.ink ?? Palette.ink).opacity(0.45) }
        if underline { text.underlineStyle = .single }
        if strike { text.strikethroughStyle = .single }
        return text
    }

    /// VoiceOver: the sentence, then each mistake.
    private var spoken: String {
        let sentence = result.marks.compactMap(\.expected).joined(separator: " ")
        let notes = result.marks.compactMap { mark -> String? in
            switch mark.kind {
            case .correct: nil
            case .miscased: String(localized: "\(mark.expected ?? "") huruf besar")
            case .wrong: String(localized: "\(mark.expected ?? ""), kamu tulis \(mark.typed ?? "")")
            case .missing: "\(mark.expected ?? "") terlewat"
            case .extra: "\(mark.typed ?? "") tambahan"
            }
        }
        return notes.isEmpty ? sentence : sentence + ". " + notes.joined(separator: ". ")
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

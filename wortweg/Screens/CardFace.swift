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
    let onReveal: () -> Void
    let onReplay: () -> Void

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
                    switch mode {
                    case .recognize: recognize(width: geo.size.width)
                    case .encode: encode(width: geo.size.width)
                    case .produce: produce(width: geo.size.width)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
        }
        .clipped()
        .contentShape(Rectangle())
        .onTapGesture { if mode == .recognize { onReveal() } }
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
        Text("Ketuk untuk arti · geser untuk jawab")
            .font(.label(15))
            .opacity(revealed ? 0 : 0.7)
            .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder private func encode(width: CGFloat) -> some View {
        HStack(spacing: Spacing.s) {
            articleLabel
            Button(action: onReplay) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.system(size: 17, weight: .black))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(
                KeyButtonStyle.secondary(
                    ground: flood?.ground ?? Palette.ground, ink: ink, radius: 22, depth: Spacing.xxs)
            )
            .accessibilityLabel("Dengar lagi")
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
            Text("Tulis dalam bahasa Jerman")
                .font(.label(15))
                .opacity(0.7)
            Text(card.gloss)
                .font(.display(44))
                .lineLimit(3)
                .minimumScaleFactor(0.5)
            Text(card.sentenceID)
                .font(.label(20))
                .opacity(0.7)
        }
    }

    // MARK: Parts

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

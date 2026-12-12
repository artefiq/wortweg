import SwiftUI
import WortwegCore

/// The typing row: ä ö ü ß keys, the answer field and Cek / Lanjut. Stays mounted between typing
/// cards so the keyboard never drops (docs/decisions/0015-native-feel-rules.md, rule 3).
/// After checking, the feedback line takes the place of the ä ö ü ß keys, right above the answer.
struct AnswerBar: View {
    /// The line shown after checking.
    struct Feedback: Equatable {
        let message: String
        let isRight: Bool
        /// Strike the typed answer through when it is wrong. Off for dictation, whose card shows
        /// the word-by-word marks instead.
        var strikesAnswer = true
    }

    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    let check: Feedback?
    let placeholder: String
    let onSubmit: () -> Void
    /// The article colour a hint has shown, which tints the answer box (0058).
    var hintColor: Article? = nil
    /// Petunjuk: shows a little more of the answer each tap. Nil hides the key.
    var onHint: (() -> Void)? = nil

    @Environment(\.flood) private var flood

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var ground: Color { flood?.ground ?? Palette.ground }
    private static let extraKeys = ["ä", "ö", "ü", "ß"]

    var body: some View {
        VStack(spacing: Spacing.xs) {
            if let check {
                Label(check.message, systemImage: check.isRight ? "checkmark" : "xmark")
                    .font(.label(17))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("answer.feedback")
                    .transition(.opacity.combined(with: .offset(y: Spacing.xs)))
            } else {
                extraKeyRow
            }
            HStack(spacing: Spacing.s) {
                field
                Button(action: onSubmit) {
                    Text(check == nil ? "Cek" : "Lanjut")
                        .font(.displayBold(18))
                        .frame(width: 112, height: 56)
                }
                .buttonStyle(KeyButtonStyle(face: ink, ink: ground))
                .accessibilityIdentifier("answer.submit")
            }
        }
    }

    private var extraKeyRow: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(Self.extraKeys, id: \.self) { key in
                Button {
                    text += key
                } label: {
                    Text(key)
                        .font(.displayBold(20))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(KeyButtonStyle.secondary(ground: ground, ink: ink, radius: 12, depth: Spacing.xxs))
                .accessibilityIdentifier("key.\(key)")
            }
            if let onHint {
                Button(action: onHint) {
                    Label("Petunjuk", systemImage: "lightbulb.fill")
                        .labelStyle(.iconOnly)
                        .font(.system(size: 17, weight: .black))
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(KeyButtonStyle.secondary(ground: ground, ink: ink, radius: 12, depth: Spacing.xxs))
                .accessibilityIdentifier("key.hint")
            }
        }
    }

    /// Typing is ignored while the result shows, so the checked answer stays as submitted.
    /// The lock sits on the field's own edits only: an earlier onChange version also undid the
    /// clear when the next card came, leaving the old answer in the field.
    private var typing: Binding<String> {
        Binding(
            get: { text },
            set: { if check == nil { text = $0 } })
    }

    private var field: some View {
        ZStack(alignment: .leading) {
            TextField("", text: typing, prompt: Text(placeholder).foregroundStyle(ink.opacity(0.4)))
                .font(.displayBold(22))
                .focused(focused)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.next)
                .onSubmit(onSubmit)
                .opacity(check == nil ? 1 : 0)
                .accessibilityIdentifier("answer.field")
            if let check {
                Text(text)
                    .font(.displayBold(22))
                    .strikethrough(check.strikesAnswer && !check.isRight, color: ink)
                    .opacity(check.isRight || !check.strikesAnswer ? 1 : 0.6)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
        .padding(.horizontal, Spacing.s)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(boxColor, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .animation(.easeOut(duration: 0.25), value: hintColor)
    }

    private var boxColor: Color {
        guard let hintColor, flood == nil else { return ground.mix(with: ink, by: 0.08) }
        return ground.mix(with: Palette.article(hintColor), by: 0.22)
    }

    static func feedback(for check: AnswerCheck) -> Feedback {
        Feedback(message: message(for: check), isRight: check.verdict.isRight)
    }

    static func feedback(for dictation: Dictation.Result) -> Feedback {
        let message =
            dictation.isPerfect
            ? String(localized: "Sempurna")
            : dictation.score == 1
                ? String(localized: "Benar semua · cek huruf besar dan kata tambahan")
                : String(localized: "\(Int((dictation.score * 100).rounded()))% kata benar")
        return Feedback(message: message, isRight: dictation.score >= DictationSpeed.passScore, strikesAnswer: false)
    }

    static func message(for check: AnswerCheck) -> String {
        switch check.verdict {
        case .correct: String(localized: "Benar")
        case .almost(.umlautSpelling): "Benar · ditulis \(check.expected)"
        case .almost(.typo): String(localized: "Hampir · cek ejaannya")
        case .almost(.nounCase): String(localized: "Hampir · kata benda pakai huruf besar")
        case .almost(.article): String(localized: "Hampir · artikelnya \(check.expected)")
        case .wrong(.ending): String(localized: "Akhiran salah · \(check.expected)")
        case .wrong(.other): "Jawabannya \(check.expected)"
        }
    }
}

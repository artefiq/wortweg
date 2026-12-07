import SwiftUI
import WortwegCore

/// The typing row: ä ö ü ß keys, the answer field and Cek / Lanjut. Stays mounted between typing
/// cards so the keyboard never drops (docs/decisions/0015-native-feel-rules.md, rule 3).
/// After checking, the feedback line takes the place of the ä ö ü ß keys, right above the answer.
struct AnswerBar: View {
    @Binding var text: String
    var focused: FocusState<Bool>.Binding
    let check: AnswerCheck?
    let placeholder: String
    let onSubmit: () -> Void

    /// What was submitted; edits after checking snap back to it.
    @State private var locked = ""
    @Environment(\.flood) private var flood

    private var ink: Color { flood?.ink ?? Palette.ink }
    private var ground: Color { flood?.ground ?? Palette.ground }
    private static let extraKeys = ["ä", "ö", "ü", "ß"]

    var body: some View {
        VStack(spacing: Spacing.xs) {
            if let check {
                Label(Self.message(for: check), systemImage: check.verdict.isRight ? "checkmark" : "xmark")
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
        .onChange(of: check) { locked = text }
        .onChange(of: text) { _, new in
            if check != nil, new != locked { text = locked }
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
        }
    }

    private var field: some View {
        ZStack(alignment: .leading) {
            TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(ink.opacity(0.4)))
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
                    .strikethrough(!check.verdict.isRight, color: ink)
                    .opacity(check.verdict.isRight ? 1 : 0.6)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
        .padding(.horizontal, Spacing.s)
        .frame(maxWidth: .infinity, minHeight: 64)
        .background(ground.mix(with: ink, by: 0.08), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    static func message(for check: AnswerCheck) -> String {
        switch check.verdict {
        case .correct: "Benar"
        case .almost(.umlautSpelling): "Benar · ditulis \(check.expected)"
        case .almost(.typo): "Hampir · cek ejaannya"
        case .almost(.nounCase): "Hampir · kata benda pakai huruf besar"
        case .wrong(.article): "Artikel salah · \(check.expected)"
        case .wrong(.ending): "Akhiran salah · \(check.expected)"
        case .wrong(.other): "Jawabannya \(check.expected)"
        }
    }
}

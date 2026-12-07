import SwiftUI
import WortwegCore

/// Free writing on the unit's theme, corrected by Apple's language model (0034). Each mistake
/// becomes a card. Time counts toward the output bar.
struct WriteView: View {
    let unit: ThemeUnit
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var checking = false
    @State private var correction: Correction?
    @State private var newCards = 0
    @State private var failed: String?
    @State private var openedAt = Date.now
    @FocusState private var focused: Bool

    /// Longest one writing can count toward the output bar.
    static let cap: TimeInterval = 600

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                HStack(alignment: .top) {
                    Text("Tulis bebas").font(.display(28)).kerning(-1)
                    Spacer()
                    Button("Tutup", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly).font(.system(size: 17, weight: .black)).frame(width: 44, height: 44)
                }
                Text(unit.writing).font(.label(17)).accessibilityIdentifier("write.task")
                if let correction {
                    result(correction)
                } else {
                    editor
                }
            }
            .padding(.horizontal, Spacing.s)
            .padding(.vertical, Spacing.xs)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Palette.ground)
        .foregroundStyle(Palette.ink)
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            TextField("Schreib auf Deutsch …", text: $text, axis: .vertical)
                .font(.system(size: 22, weight: .semibold))
                .lineLimit(5...12)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.sentences)
                .focused($focused)
                .padding(Spacing.s)
                .background(Palette.ground.mix(with: Palette.ink, by: 0.06), in: .rect(cornerRadius: 16))
                .accessibilityIdentifier("write.field")
                .onAppear { focused = true }
            if let failed {
                Text(failed).font(.label(15)).accessibilityIdentifier("write.failed")
            }
            Button {
                Task { await check() }
            } label: {
                HStack(spacing: Spacing.s) {
                    if checking { Mascot(mood: .idle, size: 32) }
                    Text(checking ? "Memeriksa…" : "Periksa").font(.display(24))
                }
                .frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            .disabled(checking || text.trimmingCharacters(in: .whitespacesAndNewlines).count < 3)
            .accessibilityIdentifier("write.check")
            if !Corrector.isAvailable {
                Text("Koreksi butuh Apple Intelligence (iPhone 15 Pro atau lebih baru, bahasa perangkat didukung).")
                    .font(.label(13)).opacity(0.6)
            }
        }
    }

    private func result(_ correction: Correction) -> some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(alignment: .center, spacing: Spacing.s) {
                Mascot(mood: correction.isClean ? .proud : .happy, size: 48)
                Text(correction.note).font(.label(17))
            }
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Tulisanmu").font(.label(13)).opacity(0.6)
                DictationMarks(result: Dictation.check(correction.original, against: correction.corrected))
            }
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Yang benar").font(.label(13)).opacity(0.6)
                Button {
                    Speaker.shared.say(correction.corrected)
                } label: {
                    Text(correction.corrected).font(.displayBold(20)).multilineTextAlignment(.leading)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("write.corrected")
            }
            ForEach(Array(correction.mistakes.enumerated()), id: \.offset) { _, mistake in
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    HStack(spacing: Spacing.xs) {
                        Text(mistake.wrong).strikethrough().opacity(0.6)
                        Image(systemName: "arrow.right").font(.system(size: 13, weight: .black))
                        Text(mistake.right)
                    }
                    .font(.displayBold(17))
                    Text(mistake.explanation).font(.label(15))
                }
            }
            if newCards > 0 {
                Text("\(newCards) kartu baru dari kesalahanmu").font(.label(15))
                    .accessibilityIdentifier("write.cards")
            }
            Button {
                dismiss()
            } label: {
                Text("Selesai").font(.display(24)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
        }
    }

    private func check() async {
        checking = true
        failed = nil
        defer { checking = false }
        do {
            let result = try await Corrector.correct(text, task: unit.writing)
            guard result.isTrustworthy else {
                failed = String(
                    localized:
                        "Koreksinya tidak bisa dipercaya kali ini (model menerjemahkan, bukan mengoreksi). Coba lagi.")
                return
            }
            store.addStudy(min(Date.now.timeIntervalSince(openedAt), Self.cap), to: .output)
            newCards = store.recordCorrection(result, unit: unit).count
            result.isClean ? Haptics.shared.celebrate() : Haptics.shared.correct()
            withAnimation(.spring(duration: 0.35)) { correction = result }
        } catch {
            failed =
                Corrector.isAvailable
                ? String(localized: "Koreksi gagal. Coba lagi sebentar.")
                : String(localized: "Koreksi butuh Apple Intelligence di perangkat ini.")
        }
    }
}

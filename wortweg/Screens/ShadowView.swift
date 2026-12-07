import SwiftUI
import WortwegCore

/// Shadowing (0034): hear a line, hold the key and say it, see which words were heard right.
/// Lines come from the unit's dialogue and examples. Time counts toward the output bar.
struct ShadowView: View {
    let lines: [ThemeUnit.Line]
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shadower = Shadower()
    @State private var index = 0
    @State private var result: Dictation.Result?
    @State private var pressing = false
    @State private var shownAt = Date.now

    private var line: ThemeUnit.Line? { lines.indices.contains(index) ? lines[index] : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack {
                Text("Shadowing").font(.label(15)).opacity(0.7)
                Spacer()
                if line != nil { Text("\(index + 1) / \(lines.count)").font(.label(15)).monospacedDigit() }
                Button("Tutup", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).font(.system(size: 17, weight: .black)).frame(width: 44, height: 44)
            }
            if let line {
                Button {
                    Speaker.shared.say(line.de)
                } label: {
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text(line.de).font(.display(32)).kerning(-1).multilineTextAlignment(.leading)
                        Text(line.id).font(.label(17)).opacity(0.6)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("shadow.line")
                heard
                Spacer()
                if result == nil { holdKey } else { nextKey }
            } else {
                Spacer()
                Mascot(mood: .proud, size: 64)
                Text("Semua kalimat sudah ditirukan.").font(.display(28)).kerning(-1)
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Text("Selesai").font(.display(24)).frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .background(Palette.ground)
        .foregroundStyle(Palette.ink)
        .task { await shadower.prepare() }
        .onAppear { play() }
    }

    @ViewBuilder private var heard: some View {
        if let result {
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Terdengar · \(Int((result.score * 100).rounded()))% kata").font(.label(13)).opacity(0.6)
                DictationMarks(result: result)
            }
            .accessibilityIdentifier("shadow.result")
        } else if case .failed(let message) = shadower.state {
            Text(message).font(.label(15)).accessibilityIdentifier("shadow.failed")
        } else if !shadower.heard.isEmpty {
            Text(shadower.heard).font(.label(20)).opacity(0.6)
        }
    }

    /// Hold to speak, release to check: the walkie-talkie gesture people already know.
    private var holdKey: some View {
        Text(holdTitle)
            .font(.display(24))
            .frame(maxWidth: .infinity, minHeight: 80)
            .foregroundStyle(Palette.ground)
            .background(Palette.ink, in: .rect(cornerRadius: 24))
            .scaleEffect(pressing ? 0.97 : 1)
            .animation(.snappy(duration: 0.12), value: pressing)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressing else { return }
                        pressing = true
                        Haptics.shared.correct()
                        Task { await shadower.start() }
                    }
                    .onEnded { _ in
                        pressing = false
                        Task { await finish() }
                    }
            )
            .accessibilityElement()
            .accessibilityLabel("Tahan untuk bicara")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("shadow.hold")
            .padding(.bottom, Spacing.xs)
    }

    private var holdTitle: String {
        switch shadower.state {
        case .preparing: String(localized: "Menyiapkan suara Jerman…")
        case .starting, .listening: String(localized: "Bicara…")
        case .transcribing: String(localized: "Memeriksa…")
        case .failed: String(localized: "Coba lagi")
        case .idle: String(localized: "Tahan untuk bicara")
        }
    }

    private var nextKey: some View {
        HStack(spacing: Spacing.s) {
            Button {
                result = nil
                play()
            } label: {
                Text("Lagi").font(.displayBold(20)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
            Button {
                result = nil
                index += 1
                play()
            } label: {
                Text("Lanjut").font(.display(24)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            .accessibilityIdentifier("shadow.next")
        }
        .padding(.bottom, Spacing.xs)
    }

    private func play() {
        shownAt = .now
        if let line { Speaker.shared.say(line.de) }
    }

    private func finish() async {
        let text = await shadower.stop()
        guard let line, !text.isEmpty else { return }
        let checked = Dictation.check(text, against: line.de)
        store.recordShadow(line.de, score: checked.score)
        store.addStudy(min(Date.now.timeIntervalSince(shownAt), StrandTime.dictationCap), to: .output)
        checked.score >= DictationSpeed.passScore ? Haptics.shared.correct() : Haptics.shared.wrong()
        withAnimation(.spring(duration: 0.3)) { result = checked }
    }
}

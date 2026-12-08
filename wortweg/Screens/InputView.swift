import SwiftUI
import WortwegCore

/// The input strand (docs/decisions/0027-input-timer.md). Before: today's episodes and one key
/// that opens YouTube and starts the timer. After coming back: confirm the minutes, how many
/// episodes were watched, and paste a few sentences that become later dictations.
struct InputView: View {
    let onClose: () -> Void

    @Environment(ProgressStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var minutes = 0
    @State private var episodes = InputAssignment.perDay
    @State private var text = ""
    @FocusState private var editing: Bool

    private var sentences: [String] { SentenceCapture.split(text) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .black))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(
                    KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink, radius: 22, depth: Spacing.xxs)
                )
                .accessibilityLabel("Tutup")
                Spacer()
                Text("Tonton").font(.label(16))
            }
            if store.watchStartedAt == nil {
                ready
            } else {
                back
            }
        }
        .padding(.horizontal, Spacing.s)
        .padding(.vertical, Spacing.xs)
        .onAppear(perform: refreshMinutes)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshMinutes() }
        }
    }

    // MARK: Before watching

    @ViewBuilder private var ready: some View {
        let assignment = store.assignment
        Text("Hari ini").font(.label(15)).opacity(0.7)
        // Course and episodes on their own lines, so the big title never breaks mid-phrase.
        Text(assignment.isCourseFinished ? assignment.title : "Nicos Weg A1\n\(assignment.episodeLabel)")
            .font(.display(44))
            .kerning(-1)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("input.title")
        Text(
            assignment.isCourseFinished
                ? String(localized: "Lanjut ke Nicos Weg A2 atau Easy German.")
                : String(
                    localized: "Tonton untuk memahami ceritanya, bukan tata bahasanya. Timer jalan selama kamu pergi.")
        )
        .font(.label(17))
        .opacity(0.7)
        Spacer()
        Button {
            store.startWatching()
            openURL(assignment.searchURL)
        } label: {
            HStack {
                Text("Tonton di YouTube").font(.display(24))
                Spacer()
                Image(systemName: "play.fill").font(.system(size: 24, weight: .black))
            }
            .padding(.horizontal, Spacing.m)
            .frame(height: 80)
        }
        .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
        .accessibilityIdentifier("input.watch")
    }

    // MARK: After watching

    @ViewBuilder private var back: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                // While typing, the adjusters fold away so the sentences and their count stay in view.
                if !editing {
                    Text("Selamat datang kembali").font(.label(15)).opacity(0.7)
                    adjuster(
                        value: String(localized: "\(minutes) mnt"), label: String(localized: "menit menonton"),
                        id: "input.minutes",
                        minus: { minutes = max(minutes - 5, 0) },
                        plus: { minutes = min(minutes + 5, InputSession.capMinutes) })
                    adjuster(
                        value: episodesLabel, label: String(localized: "yang ditonton"), id: "input.episodes",
                        minus: { episodes = max(episodes - 1, 0) },
                        plus: { episodes = min(episodes + 1, store.assignment.episodes.count) })
                }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text("3–5 kalimat dari episode").font(.label(17))
                    TextField("Tempel atau ketik di sini", text: $text, axis: .vertical)
                        .font(.label(20))
                        .lineLimit(4...8)
                        .autocorrectionDisabled()
                        .focused($editing)
                        .padding(Spacing.s)
                        .background(
                            Palette.ground.mix(with: Palette.ink, by: 0.08),
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                        )
                        .accessibilityIdentifier("input.sentences")
                    Text(
                        sentences.isEmpty
                            ? String(localized: "Didiktekan mulai besok")
                            : String(localized: "\(sentences.count) kalimat · didiktekan mulai besok")
                    )
                    .font(.label(15))
                    .opacity(0.7)
                    .accessibilityIdentifier("input.count")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .animation(.snappy, value: editing)
        HStack(spacing: Spacing.s) {
            Button {
                store.cancelWatching()
                onClose()
            } label: {
                Text("Batal").font(.displayBold(20)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
            .accessibilityIdentifier("input.cancel")
            Button(action: save) {
                Text("Simpan").font(.displayBold(20)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            .accessibilityIdentifier("input.save")
        }
    }

    private var episodesLabel: String {
        let range = store.assignment.episodes
        switch episodes {
        case 0: return String(localized: "Belum ada")
        case 1: return "Folge \(range.lowerBound)"
        default: return "Folge \(range.lowerBound)–\(range.lowerBound + episodes - 1)"
        }
    }

    private func adjuster(
        value: String, label: String, id: String, minus: @escaping () -> Void, plus: @escaping () -> Void
    ) -> some View {
        HStack(spacing: Spacing.s) {
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.display(40))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .contentTransition(.numericText())
                Text(label).font(.label(15)).opacity(0.7)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(id)
            Spacer()
            stepKey("minus", action: minus, label: String(localized: "Kurangi"))
            stepKey("plus", action: plus, label: String(localized: "Tambah"))
        }
    }

    private func stepKey(_ symbol: String, action: @escaping () -> Void, label: String) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .black))
                .frame(width: 56, height: 56)
        }
        .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink, radius: 28))
        .accessibilityLabel(label)
    }

    private func refreshMinutes() {
        if let watched = store.watchedMinutes() { minutes = watched }
    }

    private func save() {
        editing = false
        store.finishWatching(minutes: minutes, episodes: episodes, sentences: sentences)
        Haptics.shared.celebrate()
        onClose()
    }
}

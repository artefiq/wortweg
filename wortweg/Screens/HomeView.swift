import SwiftUI
import WortwegCore

/// One job: start learning. Giant count of waiting cards and one LOS button
/// (docs/decisions/0004-home-screen.md).
struct HomeView: View {
    struct PracticeKey: Identifiable {
        let kind: RunKind
        let title: String
        let icon: String
        /// Today's minutes, or why it is not available yet.
        let detail: String
        let isReady: Bool
        let action: () -> Void

        var id: String { title }
    }

    let queue: RunQueue
    /// Today's minutes per strand.
    var time = StrandTime()
    /// Demo mode is on (0060): say so, so nobody mistakes it for the real progress.
    var isDemo = false
    /// Today's input assignment while the input bar is not full yet (0027).
    var input: String? = nil
    var onInput: () -> Void = {}
    /// Output and fluency practice (0029, 0030).
    var practice: [PracticeKey] = []
    var onSettings: () -> Void = {}
    /// Opens the A1→C1 map with the theme units (0033, 0035).
    var onJourney: () -> Void = {}
    /// The first unit whose grammar is not mastered yet, shown on Home (0051). Nil hides it.
    var nextUnit: NextUnit? = nil
    let onStart: () -> Void

    private var canStart: Bool { !queue.next(1).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: Spacing.s) {
                StrandBars(time: time)
                Button(action: onJourney) {
                    Image(systemName: "map.fill")
                        .font(.system(size: 17, weight: .black))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Jalan")
                .accessibilityIdentifier("home.journey")
                Button(action: onSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 17, weight: .black))
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pengaturan")
                .accessibilityIdentifier("home.settings")
            }
            if isDemo {
                Label("Mode demo · progress asli aman", systemImage: "theatermasks.fill")
                    .font(.displayBold(15))
                    .padding(.horizontal, Spacing.s)
                    .padding(.vertical, Spacing.xs)
                    .background(Palette.ink.opacity(0.1), in: Capsule())
                    .padding(.top, Spacing.xs)
                    .accessibilityIdentifier("home.demo")
            }
            if let nextUnit {
                unitKey(nextUnit)
                    .padding(.top, Spacing.xs)
            }
            Spacer(minLength: Spacing.m)
            Text("\(queue.waitingCount)")
                .font(.display(200))
                .kerning(-8)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            HStack(alignment: .bottom, spacing: Spacing.s) {
                Text(headline)
                    .font(.display(56))
                    .kerning(-2)
                    // Always both lines; the big number above shrinks instead.
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Mascot(mood: canStart ? .idle : .sleepy, size: 56)
                    .padding(.bottom, Spacing.xs)
            }
            // Only the countdown ticks; the rest of Home stays still so taps are never lost.
            TimelineView(.periodic(from: .now, by: 15)) { context in
                Text(caption(at: context.date))
                    .font(.label(17))
                    .padding(.top, Spacing.s)
                    .accessibilityIdentifier("home.caption")
            }
            Spacer(minLength: Spacing.m)
            if let input {
                Button(action: onInput) {
                    HStack(spacing: Spacing.s) {
                        Image(systemName: "play.fill").font(.system(size: 17, weight: .black))
                        VStack(alignment: .leading, spacing: 0) {
                            Text("Tonton").font(.label(13)).opacity(0.7)
                            Text(input).font(.displayBold(17)).lineLimit(1).minimumScaleFactor(0.7)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, Spacing.m)
                    .frame(minHeight: 64)
                }
                .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
                .accessibilityIdentifier("home.input")
                .padding(.bottom, Spacing.s)
            }
            if !practice.isEmpty {
                HStack(spacing: Spacing.s) {
                    ForEach(practice) { key in practiceKey(key) }
                }
                .padding(.bottom, Spacing.s)
            }
            Button(action: onStart) {
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("LOS").font(.display(32))
                        Text("Kartu hari ini").font(.label(13)).opacity(0.7)
                    }
                    Spacer()
                    Image(systemName: "arrow.right")
                        .font(.system(size: 28, weight: .black))
                        .symbolEffect(.wiggle.right, options: .repeat(.periodic(delay: 1.2)))
                }
                .padding(.horizontal, Spacing.m)
                .frame(height: 80)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            .disabled(!canStart)
            .opacity(canStart ? 1 : 0.3)
            .accessibilityIdentifier("home.los")
        }
        .padding(.horizontal, Spacing.s)
        .padding(.top, Spacing.xs)
        .padding(.bottom, Spacing.xs)
    }

    /// The next theme unit, as one key under the strand bars (0051).
    struct NextUnit {
        let number: Int
        let theme: String
        let grammar: String
        let onOpen: () -> Void
    }

    private func unitKey(_ unit: NextUnit) -> some View {
        Button(action: unit.onOpen) {
            HStack(spacing: Spacing.s) {
                Image(systemName: "book.closed.fill").font(.system(size: 17, weight: .black))
                VStack(alignment: .leading, spacing: 0) {
                    Text("Unit \(unit.number) · \(unit.theme)").font(.label(13)).opacity(0.7)
                    Text(unit.grammar).font(.displayBold(17)).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer()
                Image(systemName: "arrow.right").font(.system(size: 17, weight: .black))
            }
            .padding(.horizontal, Spacing.m)
            .frame(minHeight: 64)
        }
        .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
        .accessibilityIdentifier("home.unit")
    }

    private func practiceKey(_ key: PracticeKey) -> some View {
        Button(action: key.action) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: key.icon).font(.system(size: 17, weight: .black))
                VStack(alignment: .leading, spacing: 0) {
                    Text(key.title).font(.displayBold(17)).lineLimit(1).minimumScaleFactor(0.7)
                    Text(key.detail).font(.label(13)).opacity(0.7).lineLimit(1).minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, Spacing.s)
            .frame(maxWidth: .infinity, minHeight: 64)
        }
        .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
        .disabled(!key.isReady)
        .opacity(key.isReady ? 1 : 0.4)
        .accessibilityIdentifier("home.\(key.kind == .output ? "output" : "fluency")")
    }

    /// German on purpose, like LOS (0039): cards waiting, words settling (0059), or done.
    private var headline: LocalizedStringKey {
        if queue.waitingCount > 0 { return "Karten\nwarten." }
        return queue.isSettling ? "Kurze\nPause." : "Alles\nerledigt."
    }

    private func caption(at now: Date) -> String {
        if let back = queue.nextLearningDue, queue.isSettling {
            let minutes = max(Int((back.timeIntervalSince(now) / 60).rounded(.up)), 1)
            return String(localized: "Kata lagi diendapkan · balik \(minutes) menit lagi")
        }
        if !canStart { return String(localized: "Selesai untuk hari ini · kembali besok") }
        return String(localized: "\(queue.due.count) ulangan · \(queue.fresh.count) kata baru")
    }
}

/// Today's four strands (form, input, output, fluency) as thin bars, widths by planned minutes
/// and fill by minutes done (0025). Tap to name them; tap again to hide.
struct StrandBars: View {
    let time: StrandTime
    @State private var showsLabels = false
    @State private var width: CGFloat = 0

    /// Each bar's share of the row matches its share of the 90 planned minutes.
    private func columnWidth(_ strand: Strand) -> CGFloat {
        let gaps = Spacing.xs * Double(Strand.allCases.count - 1)
        let total = Double(Strand.allCases.map(\.targetMinutes).reduce(0, +))
        return max(width - gaps, 0) * Double(strand.targetMinutes) / total
    }

    var body: some View {
        Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.2)) { showsLabels.toggle() }
        } label: {
            HStack(alignment: .top, spacing: Spacing.xs) {
                ForEach(Strand.allCases, id: \.self) { strand in
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        bar(strand)
                        if showsLabels {
                            Text("\(strand.title)\n\(time.minutes(strand))/\(strand.targetMinutes) mnt")
                                .font(.label(13))
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .frame(width: columnWidth(strand), alignment: .leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: {
                width = $0
            }
            .padding(.vertical, Spacing.s)
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: showsLabels)
        .accessibilityElement()
        .accessibilityLabel("Hari ini")
        .accessibilityValue(
            Strand.allCases.map { String(localized: "\($0.title) \(time.minutes($0)) dari \($0.targetMinutes) menit") }
                .joined(separator: ", ")
        )
        .accessibilityIdentifier("home.strands")
    }

    private func bar(_ strand: Strand) -> some View {
        Capsule()
            .fill(.primary.opacity(0.18))
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule().fill(.primary)
                        .frame(width: geo.size.width * time.fraction(strand))
                }
            }
            .frame(height: 6)
    }
}

extension Strand {
    /// Indonesian names from the home-screen decision (0004).
    var title: String {
        switch self {
        case .form: String(localized: "Bentuk")
        case .input: String(localized: "Input")
        case .output: String(localized: "Output")
        case .fluency: String(localized: "Lancar")
        }
    }
}

#Preview {
    HomeView(queue: RunQueue(deck: SampleDeck.a1, states: [:], now: .now), onStart: {})
}

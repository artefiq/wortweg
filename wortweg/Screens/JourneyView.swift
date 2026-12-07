import SwiftUI
import WortwegCore

/// The road from A1 to C1 (0035) with A1's theme units as stops (0033). Opened from Home's
/// map key; units open their dialogue, grammar and drills.
struct JourneyView: View {
    @Environment(ProgressStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.m) {
                    header
                    ForEach(Level.allCases, id: \.self) { level in
                        levelSection(level)
                    }
                }
                .padding(.horizontal, Spacing.s)
                .padding(.bottom, Spacing.xl)
            }
            .background(Palette.ground)
            .navigationDestination(for: String.self) { id in
                if let unit = Units.a1.first(where: { $0.id == id }) { UnitView(unit: unit) }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tutup", systemImage: "xmark") { dismiss() }
                        .accessibilityIdentifier("journey.close")
                }
            }
        }
        .foregroundStyle(Palette.ink)
    }

    private var header: some View {
        let known = store.knownWords
        let level = Level.current(knownWords: known)
        return VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Jalan ke C1").font(.display(40)).kerning(-2)
            Text(
                String(
                    localized:
                        "\(known) kata hafal · \(store.totalHours().formatted(.number.precision(.fractionLength(1)))) jam belajar"
                )
            )
            .font(.label(17))
            .accessibilityIdentifier("journey.summary")
            Text("Sekarang: \(level.rawValue)").font(.label(15)).opacity(0.7)
        }
    }

    private func levelSection(_ level: Level) -> some View {
        let known = store.knownWords
        let current = Level.current(knownWords: known)
        let isPast = (Level.allCases.firstIndex(of: level) ?? 0) < (Level.allCases.firstIndex(of: current) ?? 0)
        let hasContent = level == .a1
        return VStack(alignment: .leading, spacing: Spacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.s) {
                Text(level.rawValue).font(.display(32))
                VStack(alignment: .leading, spacing: 0) {
                    Text(level.months).font(.label(13)).opacity(0.7)
                    Text(level.targetWords.map { "\($0.formatted()) kata" } ?? "luwes")
                        .font(.label(13)).opacity(0.7)
                }
                Spacer()
                if isPast { Image(systemName: "checkmark.seal.fill").font(.system(size: 24, weight: .black)) }
            }
            Text(level.goal).font(.label(15))
            ProgressBar(fraction: isPast ? 1 : level.fraction(knownWords: known))
            if hasContent {
                VStack(spacing: Spacing.xs) {
                    ForEach(Array(Units.a1.enumerated()), id: \.element.id) { index, unit in
                        NavigationLink(value: unit.id) { unitRow(unit, number: index + 1) }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("journey.unit.\(unit.id)")
                    }
                }
            } else {
                Text("Materi menyusul, satu tahap sebelum kamu sampai.")
                    .font(.label(13)).opacity(0.5)
            }
        }
        .padding(Spacing.s)
        .background(
            Palette.ground.mix(with: Palette.ink, by: level == current ? 0.08 : 0.04), in: .rect(cornerRadius: 24)
        )
        .opacity(hasContent || isPast || level == current ? 1 : 0.6)
    }

    private func unitRow(_ unit: ThemeUnit, number: Int) -> some View {
        let words = store.unitWords(unit)
        let mastered = store.isMastered(unit.grammar)
        return HStack(spacing: Spacing.s) {
            ZStack {
                Circle().fill(mastered ? Palette.ink : Palette.ink.opacity(0.12))
                Text("\(number)").font(.displayBold(15)).foregroundStyle(mastered ? Palette.ground : Palette.ink)
            }
            .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text("\(unit.theme) · \(unit.title)").font(.displayBold(15))
                Text(unit.grammar.title).font(.label(13)).opacity(0.7)
                ProgressBar(fraction: words.fraction, height: 4)
            }
            Text("\(words.known)/\(words.total)").font(.label(13)).monospacedDigit()
            Image(systemName: "chevron.right").font(.system(size: 13, weight: .black)).opacity(0.5)
        }
        .padding(.vertical, Spacing.xs)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityValue(mastered ? "Tata bahasa dikuasai" : "")
    }
}

/// A thin capsule filled to `fraction`.
struct ProgressBar: View {
    let fraction: Double
    var height: CGFloat = 6

    var body: some View {
        Capsule()
            .fill(.primary.opacity(0.18))
            .overlay(alignment: .leading) {
                GeometryReader { geo in
                    Capsule().fill(.primary).frame(width: geo.size.width * min(max(fraction, 0), 1))
                }
            }
            .frame(height: height)
    }
}

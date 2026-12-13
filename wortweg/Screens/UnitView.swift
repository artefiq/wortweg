import SwiftUI
import WortwegCore

/// One theme unit (0033): the dialogue to hear, the grammar point explained in Indonesian,
/// and the drills.
struct UnitView: View {
    let unit: ThemeUnit
    @Environment(ProgressStore.self) private var store
    @State private var drilling = false
    @State private var writing = false
    @State private var shadowing = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.m) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(unit.theme).font(.display(40)).kerning(-2)
                    let words = store.unitWords(unit)
                    Text("\(unit.title) · \(words.known) dari \(words.total) kata hafal").font(.label(15)).opacity(0.7)
                }
                dialogue
                grammar
                Button {
                    drilling = true
                } label: {
                    HStack {
                        Text("Latihan").font(.display(24))
                        Spacer()
                        Text(scoreText).font(.label(15))
                        Image(systemName: "arrow.right").font(.system(size: 20, weight: .black))
                    }
                    .padding(.horizontal, Spacing.m)
                    .frame(height: 64)
                }
                .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
                .accessibilityIdentifier("unit.drill")
                HStack(spacing: Spacing.s) {
                    secondaryKey(String(localized: "Shadowing"), icon: "waveform", id: "unit.shadow") {
                        shadowing = true
                    }
                    secondaryKey(String(localized: "Tulis bebas"), icon: "pencil.line", id: "unit.write") {
                        writing = true
                    }
                }
                wordList
            }
            .padding(.horizontal, Spacing.s)
            .padding(.bottom, Spacing.xl)
        }
        .background(Palette.ground)
        .fullScreenCover(isPresented: $drilling) {
            DrillView(point: unit.grammar).readableColumn().background(Palette.ground)
        }
        .fullScreenCover(isPresented: $writing) { WriteView(unit: unit).readableColumn().background(Palette.ground) }
        .fullScreenCover(isPresented: $shadowing) {
            ShadowView(lines: unit.dialogue + unit.grammar.examples).readableColumn().background(Palette.ground)
        }
    }

    private func secondaryKey(_ title: String, icon: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Spacing.xs) {
                Image(systemName: icon).font(.system(size: 17, weight: .black))
                Text(title).font(.displayBold(17))
            }
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
        .accessibilityIdentifier(id)
    }

    private var scoreText: String {
        guard let best = store.grammarScores[unit.grammar.id] else { return "\(unit.grammar.drills.count) soal" }
        return "terbaik \(Int((best * 100).rounded()))%"
    }

    private var dialogue: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text("Dialog").font(.label(17))
                Spacer()
                Button("Putar", systemImage: "play.fill") { Speaker.shared.sayAll(unit.dialogue.map(\.de)) }
                    .font(.label(15))
                    .accessibilityIdentifier("unit.play")
            }
            ForEach(Array(unit.dialogue.enumerated()), id: \.offset) { index, line in
                lineButton(line, speaker: index.isMultiple(of: 2) ? "A" : "B")
            }
        }
    }

    private var grammar: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text(unit.grammar.title).font(.display(24)).kerning(-1)
            ForEach(unit.grammar.explanation, id: \.self) { paragraph in
                Text(paragraph).font(.system(size: 17, weight: .medium))
            }
            table
            VStack(alignment: .leading, spacing: Spacing.xs) {
                ForEach(Array(unit.grammar.examples.enumerated()), id: \.offset) { _, line in
                    lineButton(line, speaker: nil)
                }
            }
        }
    }

    private var table: some View {
        Grid(alignment: .leading, horizontalSpacing: Spacing.s, verticalSpacing: Spacing.xs) {
            ForEach(Array(unit.grammar.table.enumerated()), id: \.offset) { row, cells in
                GridRow {
                    ForEach(Array(cells.enumerated()), id: \.offset) { column, cell in
                        // A second line is the cell's meaning, e.g. "ihr" over "kalian".
                        let lines = cell.split(separator: "\n", maxSplits: 1).map(String.init)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(lines.first ?? "")
                                .font(row == 0 ? .label(13) : .displayBold(15))
                            if lines.count > 1 {
                                Text(lines[1]).font(.label(12)).opacity(0.6)
                            }
                        }
                        .opacity(row == 0 ? 0.6 : 1)
                    }
                }
                if row == 0 { Divider() }
            }
        }
        .padding(Spacing.s)
        .background(Palette.ground.mix(with: Palette.ink, by: 0.06), in: .rect(cornerRadius: 16))
        .accessibilityIdentifier("unit.table")
    }

    /// Every word of the unit with its meaning, so nothing in the dialogue, table or drills is
    /// unknown (0061). Tap to hear it.
    private var wordList: some View {
        let ids = Set(Deck.a1Themes[unit.id] ?? [])
        let words = Deck.a1.filter { ids.contains($0.id) && !$0.isPairSlot && !$0.gloss.isEmpty }
        return VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Kata di unit ini").font(.display(24)).kerning(-1)
            ForEach(words) { card in
                Button {
                    Speaker.shared.say(card.spokenHeadword)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                        Text(card.spokenHeadword)
                            .font(.displayBold(17))
                            .foregroundStyle(Palette.article(card.article))
                        Spacer(minLength: Spacing.xs)
                        Text(card.gloss).font(.label(15)).opacity(0.7).multilineTextAlignment(.trailing)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, Spacing.s)
        .accessibilityIdentifier("unit.words")
    }

    private func lineButton(_ line: ThemeUnit.Line, speaker: String?) -> some View {
        Button {
            Speaker.shared.say(line.de)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                if let speaker { Text(speaker).font(.label(13)).opacity(0.5).frame(width: 16) }
                VStack(alignment: .leading, spacing: 0) {
                    Text(line.de).font(.displayBold(17))
                    Text(line.id).font(.label(13)).opacity(0.6)
                }
                Spacer(minLength: 0)
                Image(systemName: "speaker.wave.2.fill").font(.system(size: 13, weight: .black)).opacity(0.4)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

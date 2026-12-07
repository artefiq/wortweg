import SwiftUI
import WortwegCore

/// Last week in numbers (0035), shown once at the start of a new week.
struct RecapView: View {
    let recap: WeeklyRecap
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text("Minggu lalu").font(.display(32)).kerning(-1)
                    Text(range).font(.label(15)).opacity(0.7)
                }
                Spacer()
                Mascot(mood: .proud, size: 48)
            }
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                Text("\(recap.totalMinutes)").font(.display(80)).kerning(-4)
                Text("/ \(WeeklyRecap.targetMinutes) menit").font(.label(17))
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("recap.minutes")
            HStack(spacing: Spacing.xs) {
                ForEach(Strand.allCases, id: \.self) { strand in
                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        ProgressBar(fraction: Double(recap.minutes[strand] ?? 0) / Double(strand.targetMinutes * 7))
                        Text("\(strand.title)\n\(recap.minutes[strand] ?? 0) mnt").font(.label(13))
                    }
                }
            }
            Grid(alignment: .leading, horizontalSpacing: Spacing.m, verticalSpacing: Spacing.xs) {
                row(String(localized: "Hari belajar"), String(localized: "\(recap.daysStudied) dari 7"))
                row(String(localized: "Ulangan"), String(localized: "\(recap.reviews)"))
                row(String(localized: "Ingat"), recap.retention.map { percent($0) } ?? "–")
                row(String(localized: "Kata baru"), String(localized: "\(recap.newWords)"))
                row(String(localized: "Diktat rata-rata"), recap.dictation.map { percent($0) } ?? "–")
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Text("Minggu ini, lanjut").font(.display(24)).frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(KeyButtonStyle(face: Palette.ink, ink: Palette.ground))
            .accessibilityIdentifier("recap.close")
        }
        .padding(Spacing.s)
        .padding(.top, Spacing.s)
        .foregroundStyle(Palette.ink)
        .background(Palette.ground)
    }

    private var range: String {
        let style = Date.FormatStyle.dateTime.day().month(.abbreviated).locale(.app)
        let last = recap.end.addingTimeInterval(-86_400)
        return "\(recap.start.formatted(style)) – \(last.formatted(style))"
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }

    private func row(_ label: String, _ value: String) -> some View {
        GridRow {
            Text(label).font(.label(17)).opacity(0.7)
            Text(value).font(.displayBold(20))
        }
    }
}

extension WeeklyRecap: @retroactive Identifiable {
    public var id: Date { start }
}

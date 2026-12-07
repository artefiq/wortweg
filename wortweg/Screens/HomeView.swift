import SwiftUI
import WortwegCore

/// One job: start learning. Giant count of waiting cards and one LOS button
/// (docs/decisions/0004-home-screen.md).
struct HomeView: View {
    let queue: RunQueue
    /// New cards were cut to 5 because reviews are piling up or slipping (0007).
    var slowedDown = false
    /// Today is done and going well: offer more new cards.
    var offerMore = false
    var onAddMore: () -> Void = {}
    let onStart: () -> Void

    private var canStart: Bool { !queue.next(1).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            StrandBars(fractions: [0, 0, 0, 0])
            Spacer(minLength: Spacing.m)
            Text("\(queue.waitingCount)")
                .font(.display(200))
                .kerning(-8)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(queue.waitingCount > 0 ? "Karten\nwarten." : "Alles\nerledigt.")
                .font(.display(56))
                .kerning(-2)
            Text(caption)
                .font(.label(17))
                .padding(.top, Spacing.s)
            Spacer(minLength: Spacing.m)
            if offerMore {
                Button(action: onAddMore) {
                    Text("+\(ProgressStore.bonusStep) kata baru")
                        .font(.displayBold(24))
                        .frame(maxWidth: .infinity, minHeight: 64)
                }
                .buttonStyle(KeyButtonStyle.secondary(ground: Palette.ground, ink: Palette.ink))
                .accessibilityIdentifier("home.more")
                .padding(.bottom, Spacing.s)
                .transition(.opacity)
            }
            Button(action: onStart) {
                HStack {
                    Text("LOS").font(.display(32))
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

    private var caption: String {
        if canStart && queue.waitingCount == 0 { return "Beberapa kartu bisa diulang lebih awal" }
        if !canStart { return offerMore ? "Selesai · kamu sedang lancar" : "Selesai untuk hari ini · kembali besok" }
        let counts = "\(queue.due.count) ulangan · \(queue.fresh.count) kata baru"
        return slowedDown ? counts + "\nKata baru dikurangi dulu sampai ulangan beres" : counts
    }
}

/// Today's four strands (form, input, output, fluency) as thin bars, widths by planned minutes.
struct StrandBars: View {
    let fractions: [Double]
    private let weights: [Double] = [25, 25, 20, 20]

    var body: some View {
        GeometryReader { geo in
            let gaps = Spacing.xs * Double(weights.count - 1)
            let unit = (geo.size.width - gaps) / weights.reduce(0, +)
            HStack(spacing: Spacing.xs) {
                ForEach(weights.indices, id: \.self) { i in
                    Capsule()
                        .fill(.primary.opacity(0.18))
                        .overlay(alignment: .leading) {
                            Capsule().fill(.primary)
                                .frame(width: unit * weights[i] * fractions[safe: i])
                        }
                        .frame(width: unit * weights[i])
                }
            }
        }
        .frame(height: 6)
        .accessibilityElement()
        .accessibilityLabel("Kemajuan hari ini")
    }
}

extension Array where Element == Double {
    fileprivate subscript(safe index: Int) -> Double {
        indices.contains(index) ? self[index] : 0
    }
}

#Preview {
    HomeView(queue: RunQueue(deck: SampleDeck.a1, states: [:], now: .now, newPerDay: 15), onStart: {})
}

import SwiftUI
import WidgetKit
import WortwegCore

/// Home Screen and Lock Screen widget: cards waiting now and today's form minutes
/// (docs/decisions/0031-reminders-and-widget.md). It reads the snapshot the app leaves in the
/// shared app group and counts forward from it, so it stays right between app launches.
@main
struct WortwegWidgets: WidgetBundle {
    var body: some Widget {
        DueWidget()
        SprintActivityWidget()
    }
}

struct DueEntry: TimelineEntry {
    let date: Date
    let waiting: Int
    let formMinutes: Int
    let formTarget: Int
}

struct DueProvider: TimelineProvider {
    private func snapshot() -> DueSnapshot? {
        guard let data = UserDefaults(suiteName: DueSnapshot.appGroup)?.data(forKey: DueSnapshot.key) else {
            return nil
        }
        return try? JSONDecoder().decode(DueSnapshot.self, from: data)
    }

    private func entry(at date: Date, from snapshot: DueSnapshot?) -> DueEntry {
        guard let snapshot else { return DueEntry(date: date, waiting: 0, formMinutes: 0, formTarget: 25) }
        return DueEntry(
            date: date, waiting: snapshot.waiting(at: date), formMinutes: snapshot.formMinutes(at: date),
            formTarget: snapshot.formTarget)
    }

    func placeholder(in context: Context) -> DueEntry {
        DueEntry(date: .now, waiting: 12, formMinutes: 10, formTarget: 25)
    }

    func getSnapshot(in context: Context, completion: @escaping (DueEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : entry(at: .now, from: snapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DueEntry>) -> Void) {
        let saved = snapshot()
        let dates = saved?.timeline(from: .now) ?? [.now]
        completion(Timeline(entries: dates.map { entry(at: $0, from: saved) }, policy: .atEnd))
    }
}

struct DueWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "due", provider: DueProvider()) { entry in
            DueWidgetView(entry: entry)
                .containerBackground(for: .widget) { Color(.systemBackground) }
        }
        .configurationDisplayName("Kartu menunggu")
        .description("Berapa kartu menunggu dan menit latihan hari ini.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct DueWidgetView: View {
    let entry: DueEntry
    @Environment(\.widgetFamily) private var family

    private var fraction: Double {
        min(Double(entry.formMinutes) / Double(max(entry.formTarget, 1)), 1)
    }

    var body: some View {
        switch family {
        case .accessoryInline:
            Text("\(entry.waiting) kartu menunggu")
        case .accessoryCircular:
            Gauge(value: fraction) {
                Text("Bentuk")
            } currentValueLabel: {
                Text("\(entry.waiting)").font(.system(size: 20, weight: .black).width(.expanded))
            }
            .gaugeStyle(.accessoryCircularCapacity)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 0) {
                Text("\(entry.waiting)").font(.system(size: 28, weight: .black).width(.expanded))
                Text("kartu menunggu").font(.system(size: 13, weight: .heavy))
                ProgressView(value: fraction)
            }
        default:
            VStack(alignment: .leading, spacing: 0) {
                Text("\(entry.waiting)")
                    .font(.system(size: family == .systemMedium ? 64 : 56, weight: .black).width(.expanded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .contentTransition(.numericText(value: Double(entry.waiting)))
                Text(entry.waiting == 0 ? "Beres" : "kartu menunggu")
                    .font(.system(size: 15, weight: .heavy))
                Spacer(minLength: 0)
                ProgressView(value: fraction)
                    .tint(.primary)
                Text("Bentuk \(entry.formMinutes)/\(entry.formTarget) mnt")
                    .font(.system(size: 12, weight: .heavy))
                    .opacity(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

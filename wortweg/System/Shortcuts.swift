import AppIntents
import Foundation
import WortwegCore

/// Where a Siri or Shortcuts request wants the app to go. The intent sets it; RootView acts on
/// it once the app is in front (0037).
@MainActor @Observable
final class AppRoute {
    static let shared = AppRoute()
    enum Destination: Equatable { case sprint, fluency, map }
    var pending: Destination?
}

/// "Start a Wortweg sprint": opens the app straight into the next sprint.
struct StartSprintIntent: AppIntent {
    static let title: LocalizedStringResource = "Mulai sprint"
    static let description = IntentDescription("Membuka Wortweg langsung ke sprint berikutnya.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRoute.shared.pending = .sprint
        return .result()
    }
}

/// Known words, fast.
struct StartFluencyIntent: AppIntent {
    static let title: LocalizedStringResource = "Mulai Kilat"
    static let description = IntentDescription("Membuka latihan kilat dengan kata yang sudah hafal.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRoute.shared.pending = .fluency
        return .result()
    }
}

/// The A1→C1 map.
struct OpenMapIntent: AppIntent {
    static let title: LocalizedStringResource = "Buka peta"
    static let description = IntentDescription("Membuka jalan dari A1 ke C1.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        AppRoute.shared.pending = .map
        return .result()
    }
}

/// "How many Wortweg cards are waiting?": answers without opening the app, from the snapshot the
/// widget reads (0031).
struct CardsWaitingIntent: AppIntent {
    static let title: LocalizedStringResource = "Kartu menunggu"
    static let description = IntentDescription("Berapa kartu yang menunggu sekarang.")

    func perform() async throws -> some IntentResult & ProvidesDialog & ReturnsValue<Int> {
        let data = UserDefaults(suiteName: DueSnapshot.appGroup)?.data(forKey: DueSnapshot.key)
        let snapshot = data.flatMap { try? JSONDecoder().decode(DueSnapshot.self, from: $0) }
        let waiting = snapshot?.waiting(at: .now) ?? 0
        let line = Reminder.message(waiting: waiting) ?? String(localized: "Tidak ada kartu menunggu. Sampai besok.")
        return .result(value: waiting, dialog: IntentDialog(stringLiteral: line))
    }
}

/// Phrases Siri knows without setup. Siri does not speak Indonesian, so the phrases are English;
/// the titles and answers stay Indonesian like the rest of the app (0037).
struct WortwegShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartSprintIntent(),
            phrases: ["Start a \(.applicationName) sprint", "Study with \(.applicationName)"],
            shortTitle: "Mulai sprint", systemImageName: "play.fill")
        AppShortcut(
            intent: StartFluencyIntent(),
            phrases: ["Start \(.applicationName) fluency", "Fast round in \(.applicationName)"],
            shortTitle: "Kilat", systemImageName: "bolt.fill")
        AppShortcut(
            intent: CardsWaitingIntent(),
            phrases: ["How many \(.applicationName) cards are waiting", "\(.applicationName) cards"],
            shortTitle: "Kartu menunggu", systemImageName: "rectangle.stack")
        AppShortcut(
            intent: OpenMapIntent(),
            phrases: ["Open the \(.applicationName) map"],
            shortTitle: "Peta", systemImageName: "map")
    }
}

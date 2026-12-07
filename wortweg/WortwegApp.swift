import SwiftData
import SwiftUI

@main
struct WortwegApp: App {
    /// UI tests launch with `-uiTesting` so every run starts from a fresh, in-memory deck.
    private let container = ProgressStore.container(
        inMemory: ProcessInfo.processInfo.arguments.contains("-uiTesting"))
    @State private var store: ProgressStore

    init() {
        AppLanguage.applyDefault()
        var defaults = UserDefaults.standard
        if ProcessInfo.processInfo.arguments.contains("-uiTesting") {
            // Fresh settings too, so the input timer and episode counter start clean each run.
            let suite = "wortweg.uiTesting"
            UserDefaults().removePersistentDomain(forName: suite)
            defaults = UserDefaults(suiteName: suite) ?? .standard
        }
        let store = ProgressStore(context: container.mainContext, defaults: defaults)
        #if DEBUG
            let known = UserDefaults.standard.integer(forKey: "seedKnown")
            if known > 0 && store.states.isEmpty { store.seedKnown(known) }
        #endif
        _store = State(initialValue: store)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
        }
        .modelContainer(container)
    }
}

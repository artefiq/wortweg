import SwiftData
import SwiftUI

@main
struct WortwegApp: App {
    /// Demo mode (0060): a separate deck in memory, so a friend can try everything without
    /// touching the real progress. Switching it rebuilds the whole app on the other store.
    @AppStorage(DemoMode.key) private var demo = false
    @State private var session: Session

    /// The store and the database behind it, swapped together when demo mode changes.
    struct Session {
        let container: ModelContainer
        let store: ProgressStore
    }

    init() {
        AppLanguage.applyDefault()
        // Each UI test starts with demo mode off, whatever an earlier test left behind.
        if ProcessInfo.processInfo.arguments.contains("-uiTesting") {
            UserDefaults.standard.removeObject(forKey: DemoMode.key)
        }
        _session = State(initialValue: Self.session(demo: UserDefaults.standard.bool(forKey: DemoMode.key)))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session.store)
                .modelContainer(session.container)
                .id(demo)
                .onChange(of: demo) { _, on in session = Self.session(demo: on) }
        }
    }

    private static func session(demo: Bool) -> Session {
        let uiTesting = ProcessInfo.processInfo.arguments.contains("-uiTesting")
        let container = ProgressStore.container(inMemory: uiTesting || demo)
        var defaults = UserDefaults.standard
        if uiTesting || demo {
            // Fresh settings too, so the input timer and episode counter start clean.
            let suite = uiTesting ? "wortweg.uiTesting" : "wortweg.demo"
            UserDefaults().removePersistentDomain(forName: suite)
            defaults = UserDefaults(suiteName: suite) ?? .standard
        }
        let store = ProgressStore(context: container.mainContext, defaults: defaults, isDemo: demo)
        if demo {
            store.seedKnown(DemoMode.knownWords, dueNow: DemoMode.dueNow)
        } else {
            #if DEBUG
                let known = UserDefaults.standard.integer(forKey: "seedKnown")
                if known > 0 && store.states.isEmpty { store.seedKnown(known) }
            #endif
        }
        return Session(container: container, store: store)
    }
}

/// Demo mode settings (0060).
enum DemoMode {
    static let key = "demoMode"
    /// Words already "known", so Kalimat, Kilat and day reviews can be shown at once.
    static let knownWords = 24
    /// Of those, how many are due now, so a sprint opens with reviews (typing, gap, meaning).
    static let dueNow = 6
}

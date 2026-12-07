import SwiftData
import SwiftUI
import WortwegCore

/// Owns the run: which screen is showing, the current sprint and the colour flood.
struct RootView: View {
    enum Screen { case home, run, beat, input }

    @State private var screen: Screen = .home
    @State private var sprint = Sprint(cards: [])
    @Environment(ProgressStore.self) private var store
    @State private var flood: Palette.Flood?
    @State private var floodOrigin: CGPoint = .zero
    @State private var floodCount = 0
    @State private var calmTask: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Palette.ground.ignoresSafeArea()
            FloodLayer(flood: flood, origin: floodOrigin).ignoresSafeArea()
            content
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
        }
        .foregroundStyle(flood?.ink ?? Palette.ink)
        .environment(\.flood, flood)
        .animation(.easeOut(duration: 0.3), value: flood)
        // Coming back from the video (or relaunching while a watch is open) lands on the input screen.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active, store.watchStartedAt != nil, screen != .input { go(.input) }
        }
    }

    @ViewBuilder private var content: some View {
        switch screen {
        case .home:
            HomeView(
                queue: store.queue(), time: store.strandTime(),
                slowedDown: Self.homeState == "behind" || store.rate().isBehind,
                offerMore: Self.homeState == "ahead" || store.canAddMore(),
                onAddMore: addMore,
                input: store.strandTime().fraction(.input) < 1 ? store.assignment.title : nil,
                onInput: { go(.input) }, onStart: start)
        case .run:
            RunView(
                sprint: $sprint,
                mode: { card in
                    Self.forcedMode
                        ?? (card.id == store.dictationCardID ? .dictate : AnswerMode.for(store.states[card.id]))
                },
                onAnswer: { card, rating in store.record(card, rating: rating) },
                onStudied: { seconds in store.addStudy(seconds, to: .form) },
                dictationSpeed: store.dictationSpeed,
                onDictated: { card, result in
                    store.recordDictation(card, result: result, speed: store.dictationSpeed)
                },
                onMilestone: { origin in floodNow(at: origin, hold: .milliseconds(700)) },
                onFinished: { origin in
                    floodNow(at: origin, hold: nil)
                    go(.beat)
                },
                onClose: goHome)
        case .input:
            InputView(onClose: goHome)
        case .beat:
            BeatView(
                xp: sprint.xp, bestCombo: sprint.bestCombo, correct: sprint.correctCount,
                total: sprint.cards.count, onContinue: start, onStop: goHome)
        }
    }

    /// Next sprint from the review queue; back home when nothing is left for today.
    /// Debug builds only: `-forceMode produce|encode|recognize|dictate` answers every card in one mode,
    /// so each mode can be checked in the simulator and UI tests without waiting days for reviews.
    private static let forcedMode: AnswerMode? = {
        #if DEBUG
            switch UserDefaults.standard.string(forKey: "forceMode") {
            case "produce": .produce
            case "encode": .encode
            case "recognize": .recognize
            case "dictate": .dictate
            default: nil
            }
        #else
            nil
        #endif
    }()

    /// Debug builds only: `-homeState ahead|behind` shows Home's "+5" offer or its slow-down note
    /// without a week of reviews behind it (0007).
    private static let homeState: String? = {
        #if DEBUG
            UserDefaults.standard.string(forKey: "homeState")
        #else
            nil
        #endif
    }()

    private func start() {
        calm()
        let cards = store.nextSprint()
        guard !cards.isEmpty else { return go(.home) }
        sprint = Sprint(cards: cards)
        go(.run)
    }

    /// "+5 kata baru": raise today's limit and go straight into the new cards.
    private func addMore() {
        store.addMoreNew()
        start()
    }

    private func goHome() {
        calm()
        go(.home)
    }

    private func go(_ next: Screen) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.9)) { screen = next }
    }

    /// Floods the screen from `origin`; returns to calm after `hold` (stays when `hold` is nil).
    private func floodNow(at origin: CGPoint, hold: Duration?) {
        calmTask?.cancel()
        floodOrigin = origin
        flood = Palette.floods[floodCount % Palette.floods.count]
        floodCount += 1
        guard let hold else { return }
        calmTask = Task {
            try? await Task.sleep(for: hold + .milliseconds(340))
            guard !Task.isCancelled else { return }
            flood = nil
        }
    }

    private func calm() {
        calmTask?.cancel()
        flood = nil
    }
}

#Preview {
    RootView()
        .environment(ProgressStore(context: ProgressStore.container(inMemory: true).mainContext))
}

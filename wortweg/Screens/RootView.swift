import SwiftData
import SwiftUI
import WortwegCore

/// Owns the run: which screen is showing, the current sprint and the colour flood.
struct RootView: View {
    enum Screen { case home, run, beat, input }

    @State private var screen: Screen = .home
    @State private var sprint = Sprint(cards: [])
    @State private var kind: RunKind = .cards
    /// When the current sprint started, for the fluency pace.
    @State private var sprintStartedAt = Date.now
    /// Shown on the beat after a fluency sprint: the pace and whether it is a record.
    @State private var beatNote: String?
    @State private var beatRecord = false
    @State private var showsSettings = false
    @State private var showsJourney = false
    /// The next unit, or one of its practices, opened from Home (0051).
    @State private var unitRoute: UnitRoute?
    @State private var recap: WeeklyRecap?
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
                .readableColumn()
                .transition(.opacity.combined(with: .scale(scale: 0.97)))
        }
        .foregroundStyle(flood?.ink ?? Palette.ink)
        .environment(\.flood, flood)
        .animation(.easeOut(duration: 0.3), value: flood)
        // Coming back from the video (or relaunching while a watch is open) lands on the input screen.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active, store.watchStartedAt != nil, screen != .input { go(.input) }
            // Leaving the app is when the widget and tomorrow's reminder must be right (0031).
            if phase == .background { Task { await store.refreshNudges() } }
        }
        .onAppear {
            Speaker.shared.baseSpeed = store.speechSpeed
            recap = store.recapToShow()
        }
        // Siri and Shortcuts land here (0037).
        .onChange(of: AppRoute.shared.pending, initial: true) { _, route in
            guard let route else { return }
            AppRoute.shared.pending = nil
            showsJourney = route == .map
            switch route {
            case .sprint: start(.cards)
            case .fluency: start(.fluency)
            case .map: break
            }
        }
        // The Lock Screen and Dynamic Island follow the sprint (0038).
        .onChange(of: sprint.index) { _, done in
            guard screen == .run else { return }
            SprintLiveActivity.shared.update(done: done, total: sprint.cards.count, combo: sprint.combo)
        }
        .onChange(of: screen) { _, next in
            if next != .run { SprintLiveActivity.shared.end() }
        }
        .fullScreenCover(isPresented: $showsJourney) { JourneyView().readableColumn().background(Palette.ground) }
        .fullScreenCover(item: $unitRoute) { route in
            Group {
                switch route {
                case .unit(let unit):
                    NavigationStack {
                        UnitView(unit: unit).toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("Tutup", systemImage: "xmark") { unitRoute = nil }
                            }
                        }
                    }
                case .drill(let unit): DrillView(point: unit.grammar)
                case .shadow(let unit): ShadowView(lines: unit.dialogue + unit.grammar.examples)
                case .write(let unit): WriteView(unit: unit)
                }
            }
            .readableColumn()
            .background(Palette.ground)
        }
        .sheet(item: $recap) { recap in RecapView(recap: recap) }
        .sheet(isPresented: $showsSettings) {
            SettingsView().presentationDetents([.medium, .large])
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
                onInput: { go(.input) },
                practice: practiceKeys,
                onSettings: { showsSettings = true },
                onJourney: { showsJourney = true },
                nextUnit: nextUnit,
                onStart: { start(.cards) })
        case .run:
            RunView(
                sprint: $sprint,
                mode: mode(for:),
                onAnswer: { card, rating in
                    // Output practises known material and leaves the schedule alone. A fluency
                    // Lagi means a known word was forgotten, so it goes back to relearning (0047).
                    switch kind {
                    case .cards: store.record(card, rating: rating)
                    case .fluency:
                        if let again = FluencyPractice.rating(
                            knewIt: rating != .again, phase: store.states[card.id]?.phase)
                        {
                            store.record(card, rating: again)
                        }
                    case .output: break
                    }
                },
                onStudied: { seconds in store.addStudy(seconds, to: kind.strand) },
                dictationSpeed: store.dictationSpeed,
                onDictated: { card, result in
                    if kind == .output {
                        store.recordOutput(card, score: result.score)
                    } else {
                        store.recordDictation(card, result: result, speed: store.dictationSpeed)
                    }
                },
                kind: kind,
                pair: store.pairQuestion,
                onPaired: { question, correct in store.recordPair(question, correct: correct) },
                onAccepted: { card in store.recordOutput(card, score: 1) },
                onMilestone: { origin in floodNow(at: origin, hold: .milliseconds(700)) },
                onFinished: { origin in
                    floodNow(at: origin, hold: nil)
                    noteFluencyPace()
                    go(.beat)
                    Task {
                        await store.offerRemindersOnce()
                        await store.refreshNudges()
                    }
                },
                onClose: goHome)
        case .input:
            InputView(onClose: goHome)
        case .beat:
            BeatView(
                xp: sprint.xp, bestCombo: sprint.bestCombo, correct: sprint.correctCount,
                total: sprint.cards.count, note: beatNote, isRecord: beatRecord, autoContinues: kind == .cards,
                onContinue: {
                    // A late auto-continue must not pull the learner back in after Berhenti.
                    guard screen == .beat else { return }
                    start(kind)
                },
                onStop: goHome)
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
            case "cloze": .cloze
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

    /// The answer mode for a card in this run. A pair slot is always a pair; output and fluency
    /// runs have one mode each; card runs follow the review phase (0023).
    private func mode(for card: StudyCard) -> AnswerMode {
        if card.isPairSlot { return .discriminate }
        switch kind {
        case .output: return .translate
        case .fluency: return .recognize
        case .cards:
            return Self.forcedMode
                ?? (card.id == store.dictationCardID ? .dictate : AnswerMode.for(store.states[card.id], card: card))
        }
    }

    /// Where Home's unit section leads (0051).
    enum UnitRoute: Identifiable {
        case unit(ThemeUnit), drill(ThemeUnit), shadow(ThemeUnit), write(ThemeUnit)

        var id: String {
            switch self {
            case .unit(let unit): "unit-\(unit.id)"
            case .drill(let unit): "drill-\(unit.id)"
            case .shadow(let unit): "shadow-\(unit.id)"
            case .write(let unit): "write-\(unit.id)"
            }
        }
    }

    /// The first A1 unit whose grammar is not mastered, or the last one when all are.
    private var nextUnit: HomeView.NextUnit? {
        guard let index = Units.a1.firstIndex(where: { !store.isMastered($0.grammar) }) ?? Units.a1.indices.last
        else { return nil }
        let unit = Units.a1[index]
        return HomeView.NextUnit(
            number: index + 1, theme: unit.theme, grammar: unit.grammar.title,
            layout: Self.homeVariant == "keys" ? .keys : .key,
            onOpen: { unitRoute = .unit(unit) }, onDrill: { unitRoute = .drill(unit) },
            onShadow: { unitRoute = .shadow(unit) }, onWrite: { unitRoute = .write(unit) })
    }

    /// Debug builds only: `-homeVariant keys` shows the unit as three keys instead of one,
    /// to compare the two layouts (0051).
    private static let homeVariant: String? = {
        #if DEBUG
            UserDefaults.standard.string(forKey: "homeVariant")
        #else
            nil
        #endif
    }()

    /// Home's output and fluency keys: whether each has material, and today's minutes.
    private var practiceKeys: [HomeView.PracticeKey] {
        let time = store.strandTime()
        return [
            HomeView.PracticeKey(
                kind: .output, title: String(localized: "Kalimat"), icon: "pencil",
                detail: store.outputSprint().isEmpty
                    ? String(localized: "Belum ada kata")
                    : String(localized: "\(time.minutes(.output))/\(Strand.output.targetMinutes) mnt"),
                isReady: !store.outputSprint().isEmpty, action: { start(.output) }),
            HomeView.PracticeKey(
                kind: .fluency, title: String(localized: "Kilat"), icon: "bolt.fill",
                detail: store.fluencySprint().isEmpty
                    ? String(localized: "Perlu \(FluencyPractice.minimumWords) kata hafal")
                    : String(localized: "\(time.minutes(.fluency))/\(Strand.fluency.targetMinutes) mnt"),
                isReady: !store.fluencySprint().isEmpty, action: { start(.fluency) }),
        ]
    }

    private func start(_ next: RunKind) {
        calm()
        kind = next
        beatNote = nil
        beatRecord = false
        let cards: [StudyCard] =
            switch next {
            case .cards: store.nextSprint()
            case .output: store.outputSprint()
            case .fluency: store.fluencySprint()
            }
        guard !cards.isEmpty else { return go(.home) }
        // Each review moves a word on to its next example sentence, so dictation, gaps and
        // Kalimat do not repeat one sentence (0053). New words start on the main sentence.
        sprint = Sprint(cards: cards.map { $0.usingSentence(store.states[$0.id]?.reps ?? 0) })
        sprintStartedAt = .now
        go(.run)
        SprintLiveActivity.shared.start(title: next.title, total: cards.count)
    }

    /// After a fluency sprint: cards per minute, saved, with a record called out (0030).
    private func noteFluencyPace() {
        guard kind == .fluency else { return }
        let pace = FluencyPractice.pace(cards: sprint.cards.count, seconds: Date.now.timeIntervalSince(sprintStartedAt))
        let isBest = store.recordPace(pace)
        beatRecord = isBest
        let shown = pace.formatted(.number.precision(.fractionLength(1)).locale(.app))
        beatNote =
            isBest ? String(localized: "\(shown) kartu/menit\nRekor baru") : String(localized: "\(shown) kartu/menit")
    }

    /// "+5 kata baru": raise today's limit and go straight into the new cards.
    private func addMore() {
        store.addMoreNew()
        start(.cards)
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

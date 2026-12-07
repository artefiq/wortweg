import Foundation
import SwiftData
import WortwegCore

/// The app's one source of review state: loads it from SwiftData, schedules answers with FSRS
/// and builds the next sprint.
@MainActor
@Observable
final class ProgressStore {
    /// Cards per sprint (docs/decisions/0003-session-shape-endless-run.md).
    static let sprintSize = 12

    /// The bundled deck. `deck` puts cards made from corrected mistakes in front of it (0034).
    private let baseDeck: [StudyCard]
    /// Cards from AI-corrected mistakes, newest first, so they are introduced soon.
    private(set) var mistakeCards: [StudyCard] = []
    var deck: [StudyCard] { mistakeCards + baseDeck }
    /// Cards one "+5" adds to today's new-card limit (0007).
    static let bonusStep = 5

    private(set) var states: [String: ReviewState] = [:]
    /// Day-review answers from the log, which steer the new-card rate (0007).
    private var reviewAnswers: [NewCardRate.Answer] = []
    /// New cards added on top of today's rate, and the day they were added.
    private var bonus: (day: Date, extra: Int)?
    /// Dictation history, oldest first, for the speed ladder and for picking sentences (0026).
    private var dictations: [DictationSpeed.Attempt] = []
    private var lastDictated: [String: Date] = [:]
    /// The card whose sentence ends the current sprint as a dictation, if any.
    private(set) var dictationCardID: String?
    /// Bumped on every study-time change so views reading `strandTime` redraw.
    private var studyRevision = 0
    /// Minimal-pair answers, oldest first (0028), and the question behind the current sprint's
    /// pair slot.
    var pairHistory: [MinimalPairs.Attempt] = []
    private(set) var pairQuestion: PairQuestion?
    /// When each card's sentence was last written in output practice (0029).
    var lastOutput: [String: Date] = [:]
    /// Best fluency pace so far, cards per minute (0030).
    var bestPace: Double = 0
    /// Best first-try score per grammar point (0033).
    var grammarScores: [String: Double] = [:]
    /// Sentences captured from input, oldest first (0027).
    private(set) var capturedSentences: [CapturedSentence] = []
    /// Where the input timer and the episode counter live. Small settings, not learning data.
    private let defaults: UserDefaults
    /// Settings storage for the extensions in other files (reminders, voice speed).
    var settings: UserDefaults { defaults }
    /// Bumped when a setting changes so views reading it redraw.
    var settingsRevision = 0
    /// The next Nicos Weg episode to watch.
    var nextEpisode: Int {
        didSet { defaults.set(nextEpisode, forKey: Keys.nextEpisode) }
    }
    /// When the learner left to watch, if they have not come back and saved yet.
    var watchStartedAt: Date? {
        didSet { defaults.set(watchStartedAt, forKey: Keys.watchStartedAt) }
    }
    func addMistakeCards(_ cards: [StudyCard]) {
        mistakeCards.insert(contentsOf: cards, at: 0)
    }

    func appendCaptured(_ sentence: CapturedSentence) {
        capturedSentences.append(sentence)
    }

    private enum Keys {
        static let nextEpisode = "input.nextEpisode"
        static let watchStartedAt = "input.watchStartedAt"
    }
    private var records: [String: CardProgress] = [:]
    let context: ModelContext
    private let scheduler = Scheduler()

    init(context: ModelContext, deck: [StudyCard] = Deck.a1, defaults: UserDefaults = .standard) {
        self.context = context
        self.baseDeck = deck
        self.defaults = defaults
        nextEpisode = max(defaults.integer(forKey: Keys.nextEpisode), 1)
        watchStartedAt = defaults.object(forKey: Keys.watchStartedAt) as? Date
        capturedSentences =
            (try? context.fetch(FetchDescriptor<CapturedSentence>(sortBy: [SortDescriptor(\.capturedAt)]))) ?? []
        mistakeCards =
            ((try? context.fetch(FetchDescriptor<MistakeNote>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])))
            ?? []).map(\.card)
        let stored = (try? context.fetch(FetchDescriptor<CardProgress>())) ?? []
        for record in stored where records[record.cardID] == nil {
            records[record.cardID] = record
            states[record.cardID] = record.state
        }
        let review = ReviewPhase.review.rawValue
        let logs =
            (try? context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.phaseBefore == review }))) ?? []
        reviewAnswers = logs.map {
            NewCardRate.Answer(at: $0.reviewedAt, phaseBefore: .review, rating: Rating(rawValue: $0.rating) ?? .again)
        }
        let attempts = (try? context.fetch(FetchDescriptor<Attempt>(sortBy: [SortDescriptor(\.at)]))) ?? []
        for attempt in attempts {
            switch attempt.kind {
            case Attempt.Kind.dictation:
                dictations.append(DictationSpeed.Attempt(speed: attempt.speed, score: attempt.score))
                lastDictated[attempt.refID] = attempt.at
            case Attempt.Kind.pair:
                pairHistory.append(
                    MinimalPairs.Attempt(pairID: attempt.refID, correct: attempt.score >= 1, at: attempt.at))
            case Attempt.Kind.output:
                lastOutput[attempt.refID] = attempt.at
            case Attempt.Kind.fluency:
                bestPace = max(bestPace, attempt.score)
            case Attempt.Kind.grammar:
                grammarScores[attempt.refID] = max(grammarScores[attempt.refID] ?? 0, attempt.score)
            default:
                break
            }
        }
    }

    /// Today's new-card rate from last week's day reviews and what is due now.
    func rate(at now: Date = .now) -> NewCardRate {
        let dueReviews = states.values.filter { $0.phase != .new && $0.due <= now }.count
        return NewCardRate(answers: reviewAnswers, dueReviews: dueReviews, now: now)
    }

    /// The rate plus any "+5" asked for today.
    func newPerDay(at now: Date = .now) -> Int {
        return rate(at: now).perDay + bonusToday(at: now)
    }

    /// True when today's cards are done, the learner is ahead and unseen cards remain.
    func canAddMore(at now: Date = .now) -> Bool {
        let queue = queue(at: now)
        return queue.due.isEmpty && queue.fresh.isEmpty && rate(at: now).canAddMore
            && deck.contains { states[$0.id] == nil || states[$0.id]?.phase == .new }
    }

    /// Adds `bonusStep` new cards to today's limit. Resets tomorrow.
    func addMoreNew(at now: Date = .now) {
        bonus = (now, bonusToday(at: now) + Self.bonusStep)
    }

    private func bonusToday(at now: Date) -> Int {
        bonus.map { Calendar.current.isDate($0.day, inSameDayAs: now) ? $0.extra : 0 } ?? 0
    }

    func queue(at now: Date = .now) -> RunQueue {
        RunQueue(deck: deck, states: states, now: now, newPerDay: newPerDay(at: now))
    }

    /// The next sprint's cards. A minimal pair takes one of the twelve places, in the middle
    /// (0028); `pairQuestion` holds it. When a card has graduated to day reviews, one of their
    /// sentences is added at the end as a dictation (0026); `dictationCardID` says which.
    func nextSprint(at now: Date = .now) -> [StudyCard] {
        var cards = queue(at: now).next(Self.sprintSize - 1)
        var random = SystemRandomNumberGenerator()
        pairQuestion = cards.isEmpty ? nil : MinimalPairs.next(history: pairHistory, using: &random)
        if let pairQuestion {
            cards.insert(.pairSlot(id: "pair-" + pairQuestion.pair.id), at: Self.pairFirst ? 0 : cards.count / 2)
        }
        let dictation = Dictation.pick(
            deck: deck, states: states, captured: capturedForDictation(at: now), excluding: Set(cards.map(\.id)),
            lastDictated: lastDictated)
        dictationCardID = cards.isEmpty ? nil : dictation?.id
        if !cards.isEmpty, let dictation { cards.append(dictation) }
        return cards
    }

    /// Today's dictation speed on the ladder.
    var dictationSpeed: DictationSpeed { DictationSpeed.current(after: dictations) }

    /// Saves a dictation. It does not touch the card's review schedule: hearing a sentence
    /// is a different skill from recalling the word.
    func recordDictation(_ card: StudyCard, result: Dictation.Result, speed: DictationSpeed, at now: Date = .now) {
        dictations.append(DictationSpeed.Attempt(speed: speed.rawValue, score: result.score))
        lastDictated[card.id] = now
        context.insert(
            Attempt(kind: Attempt.Kind.dictation, refID: card.id, at: now, speed: speed.rawValue, score: result.score))
        try? context.save()
    }

    func record(_ card: StudyCard, rating: Rating, at now: Date = .now) {
        let before = states[card.id] ?? .new(cardID: card.id)
        let after = scheduler.review(before, rating: rating, at: now)
        let record =
            records[card.id]
            ?? {
                let fresh = CardProgress(cardID: card.id)
                context.insert(fresh)
                records[card.id] = fresh
                return fresh
            }()
        record.apply(after)
        states[card.id] = after
        let elapsed = before.lastReview.map { now.timeIntervalSince($0) / 86_400 } ?? 0
        if before.phase == .review {
            reviewAnswers.append(NewCardRate.Answer(at: now, phaseBefore: .review, rating: rating))
        }
        context.insert(
            ReviewLog(cardID: card.id, rating: rating, reviewedAt: now, elapsedDays: elapsed, phaseBefore: before.phase)
        )
        try? context.save()
    }

    /// Today's minutes per strand, for the bars on Home.
    func strandTime(at now: Date = .now) -> StrandTime {
        _ = studyRevision
        return studyDay(for: now, create: false)?.time ?? StrandTime()
    }

    /// Adds study time to today's strand. Ignores zero and negative time.
    func addStudy(_ seconds: TimeInterval, to strand: Strand, at now: Date = .now) {
        guard seconds > 0, let day = studyDay(for: now, create: true) else { return }
        day.add(seconds, to: strand)
        studyRevision += 1
        try? context.save()
    }

    private func studyDay(for date: Date, create: Bool) -> StudyDay? {
        let key = StudyDay.key(for: date)
        let descriptor = FetchDescriptor<StudyDay>(predicate: #Predicate { $0.day == key })
        if let found = try? context.fetch(descriptor).first { return found }
        guard create else { return nil }
        let fresh = StudyDay(day: key)
        context.insert(fresh)
        return fresh
    }

    /// Debug builds only: `-pairFirst` puts the minimal pair first in the sprint, so it can be
    /// checked in the simulator and UI tests without answering five cards first.
    private static let pairFirst: Bool = {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "pairFirst")
        #else
            false
        #endif
    }()

    #if DEBUG
        /// Debug builds only (`-seedKnown N`): marks the first `count` cards as graduated to
        /// day reviews, so output and fluency practice have material on a fresh install.
        func seedKnown(_ count: Int, at now: Date = .now) {
            for card in deck.prefix(count) {
                let state = ReviewState(
                    cardID: card.id, phase: .review, memory: MemoryState(stability: 10, difficulty: 5),
                    due: now.addingTimeInterval(86_400 * 5), lastReview: now.addingTimeInterval(-86_400),
                    firstSeen: now.addingTimeInterval(-86_400 * 3), reps: 3, lapses: 0)
                let record = CardProgress(cardID: card.id)
                record.apply(state)
                context.insert(record)
                records[card.id] = record
                states[card.id] = state
            }
            try? context.save()
        }
    #endif

    static func container(inMemory: Bool) -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        do {
            return try ModelContainer(
                for: CardProgress.self, ReviewLog.self, StudyDay.self, Attempt.self, CapturedSentence.self,
                MistakeNote.self,
                configurations: config)
        } catch {
            fatalError("Could not open the progress store: \(error)")
        }
    }
}

import Foundation
import SwiftData
import WortwegCore

/// Theme units, grammar, the A1→C1 map and the weekly recap (0033, 0035).
extension ProgressStore {
    func unitWords(_ unit: ThemeUnit) -> Units.WordProgress {
        Units.words(cardIDs: Deck.a1Themes[unit.id] ?? [], states: states)
    }

    func isMastered(_ point: GrammarPoint) -> Bool {
        (grammarScores[point.id] ?? 0) >= Units.masteredAt
    }

    /// Saves a finished drill pass. Returns true when this pass mastered the point for the first time.
    @discardableResult
    func recordGrammar(_ point: GrammarPoint, score: Double, at now: Date = .now) -> Bool {
        let wasMastered = isMastered(point)
        grammarScores[point.id] = max(grammarScores[point.id] ?? 0, score)
        context.insert(Attempt(kind: Attempt.Kind.grammar, refID: point.id, at: now, speed: 1, score: score))
        try? context.save()
        return !wasMastered && isMastered(point)
    }

    /// Words in day reviews: the map's measure of how far along the learner is.
    var knownWords: Int { states.values.filter { $0.phase == .review }.count }

    /// All study time ever, in hours.
    func totalHours() -> Double {
        _ = strandTime()
        let days = (try? context.fetch(FetchDescriptor<StudyDay>())) ?? []
        let seconds = days.map { day in Strand.allCases.map { day.time.seconds($0) }.reduce(0, +) }.reduce(0, +)
        return seconds / 3_600
    }

    // MARK: Weekly recap

    private static let recapShownKey = "recap.lastShown"

    func weeklyRecap(at now: Date = .now) -> WeeklyRecap {
        let days = (try? context.fetch(FetchDescriptor<StudyDay>())) ?? []
        let logs = (try? context.fetch(FetchDescriptor<ReviewLog>())) ?? []
        let dictation = Attempt.Kind.dictation
        let dictations =
            (try? context.fetch(FetchDescriptor<Attempt>(predicate: #Predicate { $0.kind == dictation }))) ?? []
        return WeeklyRecap(
            now: now,
            days: Dictionary(days.map { ($0.day, $0.time) }, uniquingKeysWith: { a, _ in a }),
            reviews: logs.filter { $0.phaseBefore == ReviewPhase.review.rawValue }.map {
                WeeklyRecap.Review(at: $0.reviewedAt, remembered: $0.rating != Rating.again.rawValue)
            },
            firstSeen: states.values.compactMap(\.firstSeen),
            dictations: dictations.map { ($0.at, $0.score) })
    }

    /// The recap to show on opening the app: once a week, and only when last week had activity.
    func recapToShow(at now: Date = .now) -> WeeklyRecap? {
        guard !isUITesting,
            WeeklyRecap.isDue(lastShown: settings.object(forKey: Self.recapShownKey) as? Date, now: now)
        else { return nil }
        settings.set(now, forKey: Self.recapShownKey)
        let recap = weeklyRecap(at: now)
        return recap.hasActivity ? recap : nil
    }

    private var isUITesting: Bool { ProcessInfo.processInfo.arguments.contains("-uiTesting") }
}

import Foundation
import SwiftData
import WortwegCore

/// The input strand (docs/decisions/0027-input-timer.md): watch outside the app, come back,
/// confirm the minutes and capture a few sentences.
extension ProgressStore {
    var assignment: InputAssignment { InputAssignment(nextEpisode: nextEpisode) }

    /// Called just before opening the video.
    func startWatching(at now: Date = .now) {
        watchStartedAt = now
    }

    /// Minutes since leaving for the video, while a watch is open.
    func watchedMinutes(at now: Date = .now) -> Int? {
        watchStartedAt.map { InputSession.minutes(from: $0, to: now) }
    }

    func cancelWatching() {
        watchStartedAt = nil
    }

    /// Saves a watch: minutes to the input strand, sentences for later dictation, and moves the
    /// episode counter on by what was watched.
    func finishWatching(minutes: Int, episodes: Int, sentences: [String], at now: Date = .now) {
        let source = assignment.title
        addStudy(Double(max(minutes, 0) * 60), to: .input, at: now)
        for text in sentences {
            let sentence = CapturedSentence(text: text, capturedAt: now, source: source)
            context.insert(sentence)
            appendCaptured(sentence)
        }
        nextEpisode += max(episodes, 0)
        watchStartedAt = nil
        try? context.save()
    }

    /// Captured sentences ready to dictate: from before today, so they are recalled after a
    /// night's sleep rather than copied from short-term memory.
    func capturedForDictation(at now: Date) -> [StudyCard] {
        let today = Calendar.current.startOfDay(for: now)
        return capturedSentences.filter { $0.capturedAt < today }.map {
            StudyCard.captured(id: $0.id, sentence: $0.text)
        }
    }
}

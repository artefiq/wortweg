import Foundation

/// Today's input assignment: the next three episodes of Nicos Weg A1 (docs/decisions/0027-input-timer.md).
public struct InputAssignment: Sendable, Equatable {
    /// Episodes in the Nicos Weg A1 course.
    public static let a1Episodes = 76
    public static let perDay = 3

    public let nextEpisode: Int

    public init(nextEpisode: Int) {
        self.nextEpisode = max(nextEpisode, 1)
    }

    public var isCourseFinished: Bool { nextEpisode > Self.a1Episodes }

    public var episodes: ClosedRange<Int> {
        let last = min(nextEpisode + Self.perDay - 1, Self.a1Episodes)
        return nextEpisode...max(last, nextEpisode)
    }

    public var title: String {
        isCourseFinished ? "Nicos Weg A1 selesai" : "Nicos Weg A1 · \(episodeLabel)"
    }

    /// "Folge 4–6", or "Folge 76" for a single episode.
    public var episodeLabel: String {
        let range = episodes
        return range.count == 1 ? "Folge \(range.lowerBound)" : "Folge \(range.lowerBound)–\(range.upperBound)"
    }

    /// A YouTube search for the day's first episode. A search, not a fixed video link, so it keeps
    /// working if DW re-uploads or renames the series.
    public var searchURL: URL {
        var parts = URLComponents()
        parts.scheme = "https"
        parts.host = "www.youtube.com"
        parts.path = "/results"
        let query = isCourseFinished ? "Nicos Weg A2" : "Nicos Weg A1 Folge \(nextEpisode)"
        parts.queryItems = [URLQueryItem(name: "search_query", value: query)]
        guard let url = parts.url else { preconditionFailure("A fixed scheme, host and path always make a URL") }
        return url
    }
}

/// Time spent watching outside the app.
public enum InputSession {
    /// Longest one session can count. A timer left running overnight should not fill a week.
    public static let capMinutes = 60

    /// Minutes between leaving for the video and coming back, rounded, 0…`capMinutes`.
    public static func minutes(from start: Date, to end: Date) -> Int {
        let minutes = Int((end.timeIntervalSince(start) / 60).rounded())
        return min(max(minutes, 0), capMinutes)
    }
}

/// Sentences pasted or typed from an episode. They become later dictations.
public enum SentenceCapture {
    public static let limit = 10

    /// Splits text into sentences at `.` `!` `?` and line breaks, keeping the punctuation.
    /// Drops single words, blanks and repeats.
    public static func split(_ text: String) -> [String] {
        var sentences: [String] = []
        for line in text.split(whereSeparator: \.isNewline) {
            var current = ""
            let characters = Array(line)
            for (i, character) in characters.enumerated() {
                current.append(character)
                let ends = ".!?".contains(character)
                let nextIsBreak = i + 1 == characters.count || characters[i + 1].isWhitespace
                if ends && nextIsBreak {
                    sentences.append(current)
                    current = ""
                }
            }
            sentences.append(current)
        }
        var seen: Set<String> = []
        return
            sentences
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.split(separator: " ").count >= 2 && seen.insert($0).inserted }
            .prefix(limit)
            .map { $0 }
    }
}

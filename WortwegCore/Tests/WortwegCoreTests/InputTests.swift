import Foundation
import Testing

@testable import WortwegCore

@Suite("Input assignment")
struct InputAssignmentTests {
    @Test("three episodes a day from where you left off")
    func assignment() {
        let today = InputAssignment(nextEpisode: 4)
        #expect(today.episodes == 4...6)
        #expect(today.title == "Nicos Weg A1 · Folge 4–6")
    }

    @Test("the last A1 episode is not overshot")
    func end() {
        #expect(InputAssignment(nextEpisode: 75).episodes == 75...76)
        #expect(InputAssignment(nextEpisode: 76).title == "Nicos Weg A1 · Folge 76")
    }

    @Test("after A1 it says so instead of inventing episodes")
    func finished() {
        let done = InputAssignment(nextEpisode: 77)
        #expect(done.isCourseFinished)
        #expect(done.title == "Nicos Weg A1 selesai")
    }

    @Test("the link searches YouTube for the first episode of the day")
    func link() {
        let url = InputAssignment(nextEpisode: 4).searchURL
        #expect(url.host() == "www.youtube.com")
        #expect(url.absoluteString.contains("Nicos%20Weg%20A1%20Folge%204"))
    }
}

@Suite("Input session")
struct InputSessionTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("minutes away round to the nearest minute")
    func minutes() {
        #expect(InputSession.minutes(from: start, to: start.addingTimeInterval(18 * 60 + 29)) == 18)
        #expect(InputSession.minutes(from: start, to: start.addingTimeInterval(18 * 60 + 31)) == 19)
    }

    @Test("a forgotten timer counts at most an hour")
    func cap() {
        #expect(InputSession.minutes(from: start, to: start.addingTimeInterval(5 * 3600)) == 60)
    }

    @Test("a clock that went backwards counts nothing")
    func negative() {
        #expect(InputSession.minutes(from: start, to: start.addingTimeInterval(-60)) == 0)
    }
}

@Suite("Sentence capture")
struct SentenceCaptureTests {
    @Test("splits pasted text into sentences, keeping their punctuation")
    func split() {
        let text = "Ich heiße Nico. Wo ist der Bahnhof?\nDas ist super!"
        #expect(SentenceCapture.split(text) == ["Ich heiße Nico.", "Wo ist der Bahnhof?", "Das ist super!"])
    }

    @Test("lines without end punctuation are sentences too")
    func lines() {
        #expect(
            SentenceCapture.split("Ich bin müde\n  Ich gehe nach Hause  ") == ["Ich bin müde", "Ich gehe nach Hause"])
    }

    @Test("drops single words, blank lines and repeats")
    func noise() {
        let text = "Hallo!\n\nIch heiße Nico.\nIch heiße Nico."
        #expect(SentenceCapture.split(text) == ["Ich heiße Nico."])
    }

    @Test("keeps at most 10 sentences")
    func limit() {
        let text = (1...15).map { "Satz Nummer \($0)." }.joined(separator: " ")
        #expect(SentenceCapture.split(text).count == 10)
    }
}

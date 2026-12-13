import XCTest

final class LaunchUITests: XCTestCase {
    fileprivate func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"] + extra
        app.launch()
        let los = app.buttons["home.los"]
        XCTAssertTrue(los.waitForExistence(timeout: 5))
        los.tap()
        return app
    }

    /// A fresh deck starts with new cards: see, hear, type it once (0023).
    @MainActor
    func testNewCardIsTypedAndMovesOnByItself() {
        let app = launch()
        let field = app.textFields["answer.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Hallo\n")
        XCTAssertTrue(app.staticTexts["2 / 9"].waitForExistence(timeout: 3))
        XCTAssertFalse((field.value as? String ?? "").contains("Hallo"), "the next card starts with an empty field")
    }

    /// A wrong typed answer shows the right one and waits for Return; the card comes back at the end.
    @MainActor
    func testWrongTypedAnswerWaitsAndRequeues() {
        let app = launch(["-forceMode", "produce"])
        let field = app.textFields["answer.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("tschüss\n")
        let feedback = app.descendants(matching: .any)["answer.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 3))
        XCTAssertTrue(feedback.label.contains("Jawabannya Hallo"), feedback.label)
        XCTAssertTrue(app.staticTexts["1 / 9"].exists, "waits on the card until Return")
        app.buttons["answer.submit"].tap()
        XCTAssertTrue(app.staticTexts["2 / 10"].waitForExistence(timeout: 3))
    }

    /// Recognition cards ask for the meaning out of four. A right pick leaves only that one, and
    /// waits for Lanjut, so the voice can finish (0057).
    @MainActor
    func testRecognizeCardAsksForTheMeaning() {
        let app = launch(["-forceMode", "recognize"])
        let right = app.buttons["choice.right"]
        XCTAssertTrue(right.waitForExistence(timeout: 5))
        let options = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'choice.wrong.' OR identifier == 'choice.right'"))
        XCTAssertEqual(options.count, 4)
        right.tap()
        let next = app.buttons["choice.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 3))
        XCTAssertEqual(options.count, 1, "only the right one stays")
        sleep(2)
        XCTAssertTrue(app.staticTexts["1 / 9"].exists, "waits for Lanjut")
        next.tap()
        XCTAssertTrue(app.staticTexts["2 / 9"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// A wrong meaning shows the right one, and the card comes back at the end of the sprint.
    @MainActor
    func testWrongMeaningShowsAnswerAndRequeues() {
        let app = launch(["-forceMode", "recognize"])
        let wrong = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'choice.wrong.'")).firstMatch
        XCTAssertTrue(wrong.waitForExistence(timeout: 5))
        let tapped = wrong.label
        let rightLabel = app.buttons["choice.right"].label
        wrong.tap()
        let next = app.buttons["choice.next"]
        XCTAssertTrue(next.waitForExistence(timeout: 3))
        // The wrong pick and the right one stay, unshuffled, so both can be read.
        let options = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH 'choice.wrong.' OR identifier == 'choice.right'"))
        XCTAssertEqual(options.count, 2)
        XCTAssertEqual(app.buttons["choice.right"].label, rightLabel)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label == %@", tapped)).firstMatch.exists)
        sleep(3)
        XCTAssertTrue(app.staticTexts["1 / 9"].exists, "stays on the card until Lanjut")
        next.tap()
        XCTAssertTrue(app.staticTexts["2 / 10"].waitForExistence(timeout: 3), "the card comes back at the end")
    }
}

extension LaunchUITests {
    /// The bars read out today's minutes and name themselves on tap (0025).
    @MainActor
    func testStrandBarsNameThemselvesOnTap() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"]
        app.launch()
        let bars = app.descendants(matching: .any)["home.strands"]
        XCTAssertTrue(bars.waitForExistence(timeout: 5))
        XCTAssertTrue(bars.value as? String ?? "" != "", "bars read out today's minutes")
        bars.tap()
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Bentuk'")).firstMatch
                .waitForExistence(timeout: 2))
    }
}

extension LaunchUITests {
    /// A perfect dictation locks in and moves on by itself (0026).
    @MainActor
    func testPerfectDictationMovesOn() {
        let app = launch(["-forceMode", "dictate"])
        let field = app.textFields["answer.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Hallo, ich bin neu hier\n")
        XCTAssertTrue(app.staticTexts["2 / 9"].waitForExistence(timeout: 4))
    }

    /// A dictation under 90% shows the marked sentence, waits for Return and comes back at the end.
    @MainActor
    func testMissedDictationShowsMarksAndRequeues() {
        let app = launch(["-forceMode", "dictate"])
        let field = app.textFields["answer.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Hallo ich bin hier\n")
        XCTAssertTrue(app.descendants(matching: .any)["dictation.marks"].waitForExistence(timeout: 3))
        let feedback = app.descendants(matching: .any)["answer.feedback"]
        XCTAssertTrue(feedback.label.contains("80% kata benar"), feedback.label)
        XCTAssertTrue(app.staticTexts["1 / 9"].exists)
        app.buttons["answer.submit"].tap()
        XCTAssertTrue(app.staticTexts["2 / 10"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// Leave for the video, come back, add sentences, save: Home offers the next episodes (0027).
    @MainActor
    func testInputRoundTrip() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"]
        app.launch()
        let input = app.buttons["home.input"]
        XCTAssertTrue(input.waitForExistence(timeout: 5))
        XCTAssertTrue(input.label.contains("Folge 1–3"), input.label)
        input.tap()
        app.buttons["input.watch"].tap()
        app.activate()
        let sentences = app.textFields["input.sentences"]
        XCTAssertTrue(sentences.waitForExistence(timeout: 5), "coming back lands on the save screen")
        sentences.tap()
        sentences.typeText("Wo ist der Bahnhof? Das ist super!")
        XCTAssertTrue(app.staticTexts["2 kalimat · didiktekan mulai besok"].waitForExistence(timeout: 2))
        app.buttons["input.save"].tap()
        XCTAssertTrue(app.buttons["home.input"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["home.input"].label.contains("Folge 4–6"), app.buttons["home.input"].label)
    }
}

extension LaunchUITests {
    /// A minimal pair: hear one word, tap one of two, see which was played (0028).
    @MainActor
    func testMinimalPairShowsWhatWasPlayed() {
        let app = launch(["-pairFirst", "YES"])
        let first = app.buttons["pair.0"]
        XCTAssertTrue(first.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["pair.1"].exists)
        first.tap()
        XCTAssertTrue(app.descendants(matching: .any)["pair.result"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["2 / 9"].waitForExistence(timeout: 4), "a pair never comes back")
    }

    /// Output: write the sentence from Indonesian; a different but right answer can be accepted (0029).
    @MainActor
    func testOutputSentenceCanBeAccepted() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting", "-seedKnown", "8"]
        app.launch()
        let output = app.buttons["home.output"]
        XCTAssertTrue(output.waitForExistence(timeout: 5))
        output.tap()
        let field = app.textFields["answer.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Hallo, ich bin hier neu\n")
        let accept = app.buttons["output.accept"]
        XCTAssertTrue(accept.waitForExistence(timeout: 3))
        accept.tap()
        XCTAssertTrue(app.staticTexts["2 / 8"].waitForExistence(timeout: 3), "accepted, so it does not come back")
    }

    /// Fluency: known words, fast; the beat shows the pace (0030).
    @MainActor
    func testFluencyRunEndsWithPace() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting", "-seedKnown", "5"]
        app.launch()
        let fluency = app.buttons["home.fluency"]
        XCTAssertTrue(fluency.waitForExistence(timeout: 5))
        fluency.tap()
        let right = app.buttons["choice.right"]
        for _ in 0..<5 {
            XCTAssertTrue(right.waitForExistence(timeout: 3))
            right.tap()
        }
        let note = app.staticTexts["beat.note"]
        XCTAssertTrue(note.waitForExistence(timeout: 5))
        XCTAssertTrue(note.label.contains("kartu/menit"), note.label)
    }

    /// Without known words, fluency waits and says why.
    @MainActor
    func testFluencyNeedsKnownWords() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"]
        app.launch()
        let fluency = app.buttons["home.fluency"]
        XCTAssertTrue(fluency.waitForExistence(timeout: 5))
        XCTAssertFalse(fluency.isEnabled)
    }
}

extension LaunchUITests {
    /// The map opens a unit; its drills grade typed gaps and tapped tiles (0033).
    @MainActor
    func testUnitDrillsFromTheMap() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"]
        app.launch()
        let journey = app.buttons["home.journey"]
        XCTAssertTrue(journey.waitForExistence(timeout: 5))
        journey.tap()
        let unit = app.buttons["journey.unit.01-grundlagen"]
        XCTAssertTrue(unit.waitForExistence(timeout: 3))
        unit.tap()
        let drill = app.buttons["unit.drill"]
        XCTAssertTrue(drill.waitForExistence(timeout: 3))
        app.swipeUp()
        drill.tap()
        let field = app.textFields["drill.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("bin\n")
        XCTAssertTrue(app.staticTexts["2 / 8"].waitForExistence(timeout: 3), "a right answer moves on")
        field.typeText("bist\n")
        XCTAssertTrue(app.staticTexts["3 / 8"].waitForExistence(timeout: 3))
        field.typeText("ist\n")
        let feedback = app.descendants(matching: .any)["drill.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 3))
        XCTAssertTrue(feedback.label.contains("Er hat ein Auto."), feedback.label)
        app.buttons["drill.submit"].tap()
        XCTAssertTrue(app.staticTexts["4 / 9"].waitForExistence(timeout: 3), "a miss comes back at the end")
    }
}

extension LaunchUITests {
    /// Settings names the German voice in use, so a robotic basic voice can be swapped (0044).
    @MainActor
    func testSettingsNamesTheVoice() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"]
        app.launch()
        let settings = app.buttons["home.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        settings.tap()
        let voice = app.descendants(matching: .any)["settings.voice"]
        XCTAssertTrue(voice.waitForExistence(timeout: 3))
        XCTAssertTrue(voice.label.hasPrefix("Suara: "), voice.label)
    }
}

extension LaunchUITests {
    /// Answers a whole recognition sprint and waits for the beat (0054).
    fileprivate func reachCardBeat() -> XCUIApplication {
        let app = launch(["-forceMode", "recognize"])
        let right = app.buttons["choice.right"]
        let stop = app.buttons["beat.stop"]
        let pair = app.buttons["pair.0"]
        let next = app.buttons["choice.next"]
        // Sound-pair cards come up in the queue too; either answer moves on.
        for _ in 0..<40 where !stop.exists {
            if next.exists {
                next.tap()
            } else if right.exists {
                right.tap()
            } else if pair.exists {
                pair.tap()
            }
            _ = stop.waitForExistence(timeout: 1.5)
        }
        XCTAssertTrue(stop.waitForExistence(timeout: 5), app.debugDescription)
        return app
    }

    /// Untouched, the card-queue beat moves on by itself (0003). On a fresh deck the first sprint
    /// fills all eight learning places, so it lands on Home, which says when the words come back (0059).
    @MainActor
    func testCardBeatMovesOnByItself() {
        let app = reachCardBeat()
        let caption = app.staticTexts["home.caption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 6), "the beat moved on")
        XCTAssertTrue(caption.label.contains("diendapkan"), caption.label)
    }

    /// One touch anywhere on the beat stops the countdown; Berhenti then goes Home (0054).
    @MainActor
    func testTouchStopsCardBeatCountdown() {
        let app = reachCardBeat()
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3)).tap()
        Thread.sleep(forTimeInterval: 6)
        XCTAssertTrue(app.buttons["beat.stop"].exists, "the beat is still showing")
        XCTAssertFalse(app.buttons["choice.right"].exists, "no new sprint started")
        app.buttons["beat.stop"].tap()
        XCTAssertTrue(app.buttons["home.los"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// Petunjuk shows the start of the word; right after a hint counts as Hard and waits (0058).
    @MainActor
    func testHintShowsStartAndRatesHard() {
        let app = launch(["-forceMode", "produce"])
        let hint = app.buttons["key.hint"]
        XCTAssertTrue(hint.waitForExistence(timeout: 5))
        hint.tap()
        let line = app.descendants(matching: .any)["card.hint"]
        XCTAssertTrue(line.waitForExistence(timeout: 2))
        XCTAssertTrue(line.label.contains("H…"), line.label)
        app.textFields["answer.field"].typeText("Hallo\n")
        let feedback = app.descendants(matching: .any)["answer.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 3))
        XCTAssertTrue(feedback.label.contains("petunjuk"), feedback.label)
        Thread.sleep(forTimeInterval: 1.2)
        XCTAssertTrue(app.staticTexts["1 / 9"].exists, "a hinted answer waits for Return")
    }

    /// The last hint step gives the answer and counts as forgotten: the card comes back.
    @MainActor
    func testLastHintGivesTheAnswer() {
        let app = launch(["-forceMode", "produce"])
        let hint = app.buttons["key.hint"]
        XCTAssertTrue(hint.waitForExistence(timeout: 5))
        hint.tap()
        hint.tap()
        let feedback = app.descendants(matching: .any)["answer.feedback"]
        XCTAssertTrue(feedback.waitForExistence(timeout: 3))
        XCTAssertTrue(feedback.label.contains("Jawabannya Hallo"), feedback.label)
        app.buttons["answer.submit"].tap()
        XCTAssertTrue(app.staticTexts["2 / 10"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// Demo mode swaps to a separate deck with known words, says so on Home, and turning it off
    /// brings back the real (here: fresh) progress (0060).
    @MainActor
    func testDemoModeTogglesASeparateDeck() {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(id)", "-uiTesting"]
        app.launch()
        let settings = app.buttons["home.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["home.demo"].exists)
        XCTAssertFalse(app.buttons["home.fluency"].isEnabled, "a fresh deck has no known words")

        settings.tap()
        let toggle = app.switches["settings.demo"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        toggle.switches.firstMatch.tap()
        XCTAssertTrue(app.descendants(matching: .any)["home.demo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["home.fluency"].isEnabled, "the demo deck has known words")

        app.buttons["home.settings"].tap()
        XCTAssertTrue(toggle.waitForExistence(timeout: 3))
        toggle.switches.firstMatch.tap()
        XCTAssertTrue(app.buttons["home.los"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any)["home.demo"].exists)
        XCTAssertFalse(app.buttons["home.fluency"].isEnabled)
    }
}

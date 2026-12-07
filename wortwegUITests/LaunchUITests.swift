import XCTest

final class LaunchUITests: XCTestCase {
    fileprivate func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"] + extra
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
        XCTAssertTrue(app.staticTexts["2 / 12"].waitForExistence(timeout: 3))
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
        XCTAssertTrue(app.staticTexts["1 / 12"].exists, "waits on the card until Return")
        app.buttons["answer.submit"].tap()
        XCTAssertTrue(app.staticTexts["2 / 13"].waitForExistence(timeout: 3))
    }

    /// Recognition cards still use Bisa / Lagi.
    @MainActor
    func testRecognizeCardUsesButtons() {
        let app = launch(["-forceMode", "recognize"])
        let bisa = app.buttons["answer.bisa"]
        XCTAssertTrue(bisa.waitForExistence(timeout: 5))
        bisa.tap()
        XCTAssertTrue(app.staticTexts["2 / 12"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// Throwing a recognition card right answers Bisa.
    @MainActor
    func testSwipeRightAnswersBisa() {
        let app = launch(["-forceMode", "recognize"])
        let card = app.descendants(matching: .any)["run.card"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        card.swipeRight(velocity: .fast)
        XCTAssertTrue(app.staticTexts["2 / 12"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// The bars read out today's minutes and name themselves on tap (0025).
    @MainActor
    func testStrandBarsNameThemselvesOnTap() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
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
        XCTAssertTrue(app.staticTexts["2 / 12"].waitForExistence(timeout: 4))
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
        XCTAssertTrue(app.staticTexts["1 / 12"].exists)
        app.buttons["answer.submit"].tap()
        XCTAssertTrue(app.staticTexts["2 / 13"].waitForExistence(timeout: 3))
    }
}

extension LaunchUITests {
    /// Leave for the video, come back, add sentences, save: Home offers the next episodes (0027).
    @MainActor
    func testInputRoundTrip() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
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

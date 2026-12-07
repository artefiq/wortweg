import XCTest

final class LaunchUITests: XCTestCase {
    @MainActor
    func testStartAndAnswerACard() {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting"]
        app.launch()

        let los = app.buttons["home.los"]
        XCTAssertTrue(los.waitForExistence(timeout: 5))
        los.tap()

        let bisa = app.buttons["answer.bisa"]
        XCTAssertTrue(bisa.waitForExistence(timeout: 5))
        bisa.tap()
        XCTAssertTrue(app.staticTexts["2 / 12"].waitForExistence(timeout: 3))
    }
}

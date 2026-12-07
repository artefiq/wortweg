import XCTest

final class LaunchUITests: XCTestCase {
    @MainActor
    func testLaunchShowsHome() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Wortweg"].waitForExistence(timeout: 5))
    }
}

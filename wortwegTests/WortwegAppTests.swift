import Testing
import WortwegCore

@testable import wortweg

@Suite("App wiring")
struct WortwegAppTests {
    @Test("app target links WortwegCore")
    func linksCore() {
        #expect(Spacing.s == 16)
    }
}

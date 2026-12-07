import Foundation
import Testing

@testable import WortwegCore

@Suite("Strand time")
struct StrandTimeTests {
    @Test("the four strands plan 90 minutes: 25 · 25 · 20 · 20")
    func targets() {
        #expect(Strand.allCases.map(\.targetMinutes) == [25, 25, 20, 20])
    }

    @Test("a bar fills by minutes against its target and stops at full")
    func fraction() {
        var time = StrandTime()
        time.add(seconds: 5 * 60, to: .form)
        #expect(time.fraction(.form) == 0.2)
        #expect(time.fraction(.input) == 0)
        time.add(seconds: 40 * 60, to: .form)
        #expect(time.fraction(.form) == 1)
        #expect(time.minutes(.form) == 45)
    }

    @Test("minutes round down, so a bar never claims time not yet spent")
    func minutes() {
        var time = StrandTime()
        time.add(seconds: 119, to: .output)
        #expect(time.minutes(.output) == 1)
    }

    @Test("time on a card counts up to a cap, so walking away does not fill the bar")
    func cardTime() {
        let shown = Date(timeIntervalSince1970: 0)
        #expect(StrandTime.cardSeconds(shownAt: shown, answeredAt: shown.addingTimeInterval(7)) == 7)
        #expect(StrandTime.cardSeconds(shownAt: shown, answeredAt: shown.addingTimeInterval(600)) == 60)
        #expect(StrandTime.cardSeconds(shownAt: shown, answeredAt: shown.addingTimeInterval(-3)) == 0)
    }

    @Test("negative time is ignored")
    func negative() {
        var time = StrandTime()
        time.add(seconds: -30, to: .form)
        #expect(time.seconds(.form) == 0)
    }
}

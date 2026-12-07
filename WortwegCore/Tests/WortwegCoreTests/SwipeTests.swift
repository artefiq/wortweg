import Testing

@testable import WortwegCore

@Suite("Swipe")
struct SwipeTests {
    @Test("past the threshold decides by direction")
    func distance() {
        #expect(Swipe.decide(translation: 120, predictedEnd: 130) == .right)
        #expect(Swipe.decide(translation: -120, predictedEnd: -130) == .left)
    }

    @Test("short of the threshold springs back")
    func short() {
        #expect(Swipe.decide(translation: 60, predictedEnd: 70) == nil)
        #expect(Swipe.decide(translation: 0, predictedEnd: 0) == nil)
    }

    @Test("a quick flick counts even when short")
    func flick() {
        #expect(Swipe.decide(translation: 40, predictedEnd: 260) == .right)
        #expect(Swipe.decide(translation: -40, predictedEnd: -260) == .left)
    }

    @Test("a flick back against the drag cancels it")
    func flickBack() {
        #expect(Swipe.decide(translation: 120, predictedEnd: 20) == nil)
    }

    @Test("progress grows to 1 at the threshold and keeps its sign")
    func progress() {
        #expect(Swipe.progress(translation: 48) == 0.5)
        #expect(Swipe.progress(translation: -96) == -1)
        #expect(Swipe.progress(translation: 300) == 1)
    }

    @Test("right means Bisa, left means Lagi")
    func ratings() {
        #expect(Swipe.Direction.right.rating == .good)
        #expect(Swipe.Direction.left.rating == .again)
    }
}

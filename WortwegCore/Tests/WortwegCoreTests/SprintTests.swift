import Testing

@testable import WortwegCore

@Suite("Sprint")
struct SprintTests {
    let cards = SampleDeck.a1

    @Test("starts on the first card at combo zero")
    func startsClean() {
        let sprint = Sprint(cards: cards)
        #expect(sprint.current == cards[0])
        #expect(sprint.combo == 0)
        #expect(sprint.xp == 0)
        #expect(sprint.position == 1)
        #expect(!sprint.isFinished)
    }

    @Test("correct answers build a combo and XP")
    func comboBuilds() {
        var sprint = Sprint(cards: cards)
        #expect(sprint.answer(knewIt: true) == .correct(combo: 1, xpGained: 12, floods: false))
        #expect(sprint.answer(knewIt: true) == .correct(combo: 2, xpGained: 14, floods: false))
        #expect(sprint.xp == 26)
        #expect(sprint.current == cards[2])
    }

    @Test("the third correct answer in a row floods")
    func thirdFloods() {
        var sprint = Sprint(cards: cards)
        sprint.answer(knewIt: true)
        sprint.answer(knewIt: true)
        #expect(sprint.answer(knewIt: true) == .correct(combo: 3, xpGained: 16, floods: true))
    }

    @Test("again resets the combo but keeps the best")
    func againResets() {
        var sprint = Sprint(cards: cards)
        sprint.answer(knewIt: true)
        sprint.answer(knewIt: true)
        #expect(sprint.answer(knewIt: false) == .again(xpGained: 2))
        #expect(sprint.combo == 0)
        #expect(sprint.bestCombo == 2)
        #expect(sprint.correctCount == 2)
    }

    @Test("finishes after the last card and ignores further answers")
    func finishes() {
        var sprint = Sprint(cards: Array(cards.prefix(2)))
        sprint.answer(knewIt: true)
        sprint.answer(knewIt: false)
        #expect(sprint.isFinished)
        #expect(sprint.current == nil)
        #expect(sprint.position == 2)
        #expect(sprint.answer(knewIt: true) == nil)
    }
}

@Suite("Reward")
struct RewardTests {
    @Test("combo bonus caps at +10", arguments: [(0, 10), (1, 12), (5, 20), (9, 20)])
    func xpCap(combo: Int, expected: Int) {
        #expect(Reward.xpForCorrect(combo: combo) == expected)
    }

    @Test("floods only at 3, 5 and 10")
    func milestones() {
        let floods = (1...12).filter(Reward.isFloodMilestone)
        #expect(floods == [3, 5, 10])
    }
}

@Suite("StudyCard")
struct StudyCardTests {
    @Test("spoken headword includes the article")
    func headword() {
        #expect(SampleDeck.a1[0].spokenHeadword == "der Zug")
    }
}

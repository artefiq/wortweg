import Foundation
import Testing

@testable import WortwegCore

@Suite("New-card rate")
struct NewCardRateTests {
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// `passed` of `total` day reviews spread over the last few days.
    func reviews(_ passed: Int, of total: Int, daysAgo: Double = 1) -> [NewCardRate.Answer] {
        (0..<total).map { i in
            NewCardRate.Answer(
                at: now.addingTimeInterval(-86_400 * daysAgo), phaseBefore: .review,
                rating: i < passed ? .good : .again)
        }
    }

    @Test("starts at 15 until there are enough day reviews to judge by")
    func noEvidence() {
        let rate = NewCardRate(answers: reviews(10, of: 10), dueReviews: 0, now: now)
        #expect(rate.accuracy == nil)
        #expect(rate.perDay == 15)
        #expect(!rate.canAddMore)
    }

    @Test("90% or better on day reviews earns 25")
    func ahead() {
        let rate = NewCardRate(answers: reviews(46, of: 50), dueReviews: 10, now: now)
        #expect(rate.perDay == 25)
        #expect(rate.canAddMore)
    }

    @Test("between 80% and 90% the rate ramps in steps of 5")
    func ramp() {
        #expect(NewCardRate(answers: reviews(85, of: 100), dueReviews: 0, now: now).perDay == 15)
        #expect(NewCardRate(answers: reviews(88, of: 100), dueReviews: 0, now: now).perDay == 20)
        #expect(NewCardRate(answers: reviews(82, of: 100), dueReviews: 0, now: now).perDay == 10)
    }

    @Test("below 80% drops to 5")
    func struggling() {
        let rate = NewCardRate(answers: reviews(30, of: 40), dueReviews: 0, now: now)
        #expect(rate.perDay == 5)
        #expect(rate.isBehind)
    }

    @Test("a backlog over 20 minutes drops to 5 even when accuracy is high")
    func backlog() {
        let rate = NewCardRate(answers: reviews(50, of: 50), dueReviews: 160, now: now)
        #expect(rate.backlogMinutes > 20)
        #expect(rate.perDay == 5)
        #expect(!rate.canAddMore)
    }

    @Test("a big backlog drops to 5 before there is any accuracy to go by")
    func backlogWithoutEvidence() {
        #expect(NewCardRate(answers: [], dueReviews: 200, now: now).perDay == 5)
    }

    @Test("only day reviews from the last 7 days count")
    func whatCounts() {
        let old = reviews(0, of: 40, daysAgo: 8)
        let learning = (0..<40).map { _ in
            NewCardRate.Answer(at: now, phaseBefore: .learning, rating: .again)
        }
        let rate = NewCardRate(answers: old + learning + reviews(30, of: 30), dueReviews: 0, now: now)
        #expect(rate.accuracy == 1)
        #expect(rate.perDay == 25)
    }

    @Test("Hard counts as remembered; only Again is a miss")
    func hardPasses() {
        let hard = (0..<30).map { _ in NewCardRate.Answer(at: now, phaseBefore: .review, rating: .hard) }
        #expect(NewCardRate(answers: hard, dueReviews: 0, now: now).accuracy == 1)
    }
}

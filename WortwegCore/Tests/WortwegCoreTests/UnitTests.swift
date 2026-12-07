import Foundation
import Testing

@testable import WortwegCore

@Suite("Theme units and grammar drills")
struct UnitTests {
    @Test("ten A1 units, each matching a deck theme, with eight drills")
    func bundled() {
        #expect(Units.a1.count == 10)
        for unit in Units.a1 {
            #expect(Deck.a1Themes[unit.id]?.isEmpty == false, "\(unit.id) has deck words")
            #expect(unit.grammar.drills.count == 8)
            #expect(!unit.dialogue.isEmpty)
            #expect(unit.grammar.table.dropFirst().allSatisfy { $0.count == unit.grammar.table[0].count })
        }
        let ids = Units.a1.flatMap { $0.grammar.drills.map(\.id) }
        #expect(Set(ids).count == ids.count)
    }

    @Test("every gap drill has exactly one gap, and every answer passes its own check")
    func drillsAreAnswerable() {
        for drill in Units.a1.flatMap(\.grammar.drills) {
            if drill.kind == .gap { #expect(drill.sentence?.components(separatedBy: "___").count == 2, "\(drill.id)") }
            for answer in drill.answers { #expect(drill.check(answer), "\(drill.id): \(answer)") }
            if drill.kind == .order {
                #expect(drill.check(drill.tiles.joined(separator: " ")) == false || drill.answers.count > 1)
            }
        }
    }

    @Test("gap answers forgive case, spaces and umlaut spellings")
    func gapCheck() {
        let drill = Drill(id: "t", kind: .gap, prompt: "", sentence: "Er ___ heute.", answers: ["fährt"])
        #expect(drill.check("fährt"))
        #expect(drill.check(" Faehrt "))
        #expect(!drill.check("fahrt"))
        #expect(!drill.check(""))
        #expect(drill.solution == "Er fährt heute.")
    }

    @Test("order answers accept any listed word order, never the shuffled tiles")
    func orderCheck() {
        let drill = Drill(
            id: "o", kind: .order, prompt: "",
            answers: ["Heute fahre ich mit dem Bus.", "Ich fahre heute mit dem Bus."])
        #expect(drill.check("Heute fahre ich mit dem Bus"))
        #expect(drill.check("ich fahre heute mit dem Bus"))
        #expect(!drill.check("Fahre heute ich mit dem Bus"))
        #expect(drill.tiles.sorted() == ["Bus", "Heute", "dem", "fahre", "ich", "mit"].sorted())
        #expect(drill.tiles != ["Heute", "fahre", "ich", "mit", "dem", "Bus"])
        #expect(drill.tiles == drill.tiles, "same order every time")
        #expect(drill.closing == ".")
    }

    @Test("a missed drill comes back once; the score counts first tries")
    func run() {
        let drills = (0..<4).map { Drill(id: "\($0)", kind: .gap, prompt: "", sentence: "___", answers: ["a"]) }
        var run = DrillRun(drills: drills)
        run.answer(right: true)
        run.answer(right: false)
        run.answer(right: true)
        run.answer(right: true)
        #expect(run.current?.id == "1")
        run.answer(right: false)
        #expect(run.isFinished, "a second miss does not requeue again")
        #expect(run.score == 0.75)
    }

    @Test("unit words count met and known cards")
    func words() {
        let now = Date(timeIntervalSince1970: 0)
        func state(_ id: String, _ phase: ReviewPhase) -> ReviewState {
            ReviewState(
                cardID: id, phase: phase, memory: nil, due: now, lastReview: now, firstSeen: now, reps: 1, lapses: 0)
        }
        let progress = Units.words(
            cardIDs: ["a", "b", "c", "d"], states: ["a": state("a", .review), "b": state("b", .learning)])
        #expect(progress == Units.WordProgress(total: 4, met: 2, known: 1))
        #expect(progress.fraction == 0.25)
    }
}

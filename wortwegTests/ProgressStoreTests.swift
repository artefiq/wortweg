import Foundation
import SwiftData
import Testing
import WortwegCore

@testable import wortweg

@MainActor
@Suite("Progress store")
struct ProgressStoreTests {
    let container = ProgressStore.container(inMemory: true)
    let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("a fresh store offers new cards in deck order")
    func freshQueue() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(store.nextSprint(at: now).map(\.id) == SampleDeck.a1.map(\.id))
    }

    @Test("answers are scheduled, logged and survive a reload")
    func persists() throws {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        store.record(SampleDeck.a1[0], rating: .good, at: now)
        #expect(store.states["zug"]?.phase == .learning)

        let reloaded = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        #expect(reloaded.states["zug"] == store.states["zug"])
        #expect(try container.mainContext.fetchCount(FetchDescriptor<ReviewLog>()) == 1)
    }

    @Test("a card in its learning step leaves the queue until it is due")
    func learningLeavesQueue() {
        let store = ProgressStore(context: container.mainContext, deck: SampleDeck.a1)
        store.record(SampleDeck.a1[0], rating: .good, at: now)
        #expect(!store.nextSprint(at: now).map(\.id).contains("zug"))
        #expect(store.nextSprint(at: now.addingTimeInterval(601)).first?.id == "zug")
    }
}

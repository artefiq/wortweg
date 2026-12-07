import Testing

@testable import WortwegCore

@Suite("Spacing scale")
struct SpacingTests {
    @Test("scale matches the documented 4/8/16/24/32/48/64 steps")
    func scaleIsDocumented() {
        #expect(Spacing.scale == [4, 8, 16, 24, 32, 48, 64])
    }

    @Test("scale is strictly increasing")
    func scaleIncreases() {
        #expect(zip(Spacing.scale, Spacing.scale.dropFirst()).allSatisfy { $0 < $1 })
    }
}

import Testing
@testable import TrackdeckCore

@Suite struct ActivationTrackerTests {
    @Test func holdingTheKeyActivatesAndReleasingDeactivates() {
        var tracker = ActivationTracker(keys: [.rightCommand])
        #expect(tracker.modifiersChanged([.rightCommand]) == .activated)
        #expect(tracker.modifiersChanged([.rightCommand, .leftShift]) == nil)
        #expect(tracker.modifiersChanged([]) == .deactivated)
        #expect(tracker.modifiersChanged([]) == nil)
    }

    @Test func theOtherSideDoesNotActivate() {
        var tracker = ActivationTracker(keys: [.rightCommand])
        #expect(tracker.modifiersChanged([.leftCommand]) == nil)
    }

    @Test(arguments: [ActivationKey.leftOption, .rightOption])
    func anySideKeyAcceptsBothSides(_ side: ActivationKey) {
        var tracker = ActivationTracker(keys: [.anyOption])
        #expect(tracker.modifiersChanged([side]) == .activated)
        #expect(tracker.modifiersChanged([]) == .deactivated)
    }

    @Test func swappingSidesOfAnAnySideKeyKeepsThePadOpen() {
        var tracker = ActivationTracker(keys: [.anyShift])
        #expect(tracker.modifiersChanged([.leftShift]) == .activated)
        #expect(tracker.modifiersChanged([.leftShift, .rightShift]) == nil)
        #expect(tracker.modifiersChanged([.rightShift]) == nil)
    }

    @Test func aCombinationNeedsEveryKey() {
        var tracker = ActivationTracker(keys: [.function, .leftControl])
        #expect(tracker.modifiersChanged([.function]) == nil)
        #expect(tracker.modifiersChanged([.function, .leftControl]) == .activated)
        #expect(tracker.modifiersChanged([.leftControl]) == .deactivated)
    }

    @Test func aShortcutStandsDownUntilTheKeyIsReleased() {
        var tracker = ActivationTracker(keys: [.rightCommand])
        #expect(tracker.modifiersChanged([.rightCommand]) == .activated)
        #expect(tracker.ordinaryKeyPressed() == .deactivated)
        #expect(tracker.ordinaryKeyPressed() == nil)
        #expect(tracker.modifiersChanged([.rightCommand, .leftShift]) == nil)
        #expect(tracker.modifiersChanged([.rightCommand]) == nil)
        #expect(tracker.modifiersChanged([]) == nil)
        #expect(tracker.modifiersChanged([.rightCommand]) == .activated)
    }

    @Test func aShortcutWithHalfOfTheCombinationStandsDownUntilAllAreReleased() {
        var tracker = ActivationTracker(keys: [.anyCommand, .anyOption])
        #expect(tracker.modifiersChanged([.leftCommand]) == nil)
        #expect(tracker.ordinaryKeyPressed() == nil)
        #expect(tracker.modifiersChanged([.leftCommand, .leftOption]) == nil)
        #expect(tracker.modifiersChanged([.leftOption]) == nil)
        #expect(tracker.modifiersChanged([.leftCommand, .leftOption]) == nil)
        #expect(tracker.modifiersChanged([]) == nil)
        #expect(tracker.modifiersChanged([.leftCommand, .rightOption]) == .activated)
    }

    @Test func typingWithoutTheKeyChangesNothing() {
        var tracker = ActivationTracker(keys: [.rightCommand])
        #expect(tracker.ordinaryKeyPressed() == nil)
        #expect(tracker.modifiersChanged([.rightCommand]) == .activated)
    }

    @Test func noKeysMeansThePadNeverOpens() {
        var tracker = ActivationTracker(keys: [])
        #expect(tracker.modifiersChanged([]) == nil)
        #expect(tracker.modifiersChanged([.leftCommand]) == nil)
    }
}

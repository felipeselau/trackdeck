import Testing
@testable import TrackdeckCore

@Suite struct KeyRecordingTests {
    private let hyper: Set<ActivationKey> = [.leftControl, .leftOption, .leftCommand]

    @Test func recordsEveryKeyOfAHyperKeyWhateverTheOrder() {
        var recording = KeyRecording()
        #expect(recording.heldChanged([.leftControl]) == nil)
        #expect(recording.heldChanged([.leftControl, .leftOption]) == nil)
        #expect(recording.heldChanged(hyper) == nil)
        #expect(recording.heldChanged([.leftCommand]) == nil)
        #expect(recording.heldChanged([]) == hyper)
    }

    @Test func recordsNothingUntilAKeyIsHeld() {
        var recording = KeyRecording()
        #expect(recording.heldChanged([]) == nil)
    }

    @Test func hyperOpensThePadOnlyWhenComplete() {
        var tracker = ActivationTracker(keys: hyper)
        #expect(tracker.modifiersChanged([.leftControl]) == nil)
        #expect(tracker.modifiersChanged([.leftControl, .leftOption]) == nil)
        #expect(tracker.modifiersChanged(hyper) == .activated)
        #expect(tracker.modifiersChanged([.leftOption, .leftCommand]) == .deactivated)
    }

    @Test func aHyperShortcutClosesThePadUntilEveryKeyIsReleased() {
        var tracker = ActivationTracker(keys: hyper)
        _ = tracker.modifiersChanged(hyper)
        #expect(tracker.ordinaryKeyPressed() == .deactivated)
        #expect(tracker.modifiersChanged([.leftControl]) == nil)
        #expect(tracker.modifiersChanged(hyper) == nil)
        #expect(tracker.modifiersChanged([]) == nil)
        #expect(tracker.modifiersChanged(hyper) == .activated)
    }

    @Test func functionRowKeysOpenThePad() {
        var tracker = ActivationTracker(keys: [.f18])
        #expect(ActivationKey.functionRowKey(79) == .f18)
        #expect(tracker.modifiersChanged([.f18]) == .activated)
        #expect(tracker.modifiersChanged([]) == .deactivated)
    }
}

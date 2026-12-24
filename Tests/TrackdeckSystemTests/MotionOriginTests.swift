import Testing
@testable import TrackdeckSystem

@Suite struct MotionOriginTests {
    private func isMouse(subtype: Int64 = 0, touch: Double = -.infinity, since: Double = 0, held: Bool = false) -> Bool {
        MotionOrigin(watchingSince: since, isButtonHeld: held).isMouse(subtype: subtype, lastTouch: touch, now: 10)
    }

    @Test func motionWithoutATouchIsTheMouse() { #expect(isMouse()) }

    @Test func aRecentTouchIsTheTrackpad() {
        #expect(!isMouse(touch: 9.95))
        #expect(isMouse(touch: 9))
    }

    @Test func theTrackpadIsNamedByItsEvents() {
        #expect(!isMouse(subtype: MotionOrigin.touchSubtype))
        #expect(!isMouse(subtype: MotionOrigin.touchSubtype, held: true))
    }

    @Test func theFirstMomentIsLeftToThePointer() { #expect(!isMouse(since: 9.95)) }

    @Test func aHeldMouseButtonIsProofEnough() { #expect(isMouse(touch: 9.95, since: 9.95, held: true)) }
}

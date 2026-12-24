import Foundation
import Testing
import TrackdeckCore
@testable import Trackdeck

@MainActor
struct FilmTests {
    private let press = TouchFrame(time: 0.05, touches: [Touch(id: 1, position: PadPoint(x: 0.25, y: 0.75))])
    private let lift = TouchFrame(time: 0.1, touches: [])

    @Test func fingerIsPresentOnlyBetweenPressAndLift() {
        var clock = FilmClock([TouchFrame(time: 0, touches: []), press, lift])
        let fingers = (0 ..< 9).map { index in
            _ = clock.advance(to: index)
            return clock.touch != nil
        }
        #expect(fingers == [false, false, false, true, true, true, false, false, false])
    }

    @Test func everyTouchReachesThePadOnce() {
        let script = DemoScript.frames(for: Configuration.starter.base)
        var clock = FilmClock(script)
        let delivered = (0 ..< FilmClock.count(for: script)).flatMap { clock.advance(to: $0) }
        #expect(delivered.map(\.time) == script.map(\.time))
    }

    @Test func filmHoldsAfterTheLastTouch() {
        #expect(FilmClock.count(for: [lift], tail: 0.9) == 60)
    }

    @Test func fingerIsMeasuredInPicturePixelsFromTheTopLeft() {
        let size = CGSize(width: 356, height: 256)
        let finger = FilmDelegate.finger(at: PadPoint(x: 0.25, y: 0.75), size: size, pixels: CGSize(width: 712, height: 512))
        #expect(finger == FilmReel.Finger(x: 0.25, y: 0.75, pixelX: 206, pixelY: 156))
    }

    @Test func filmFlagIsRead() {
        guard case .film(let folder) = LaunchMode.parse(["Trackdeck", "--film", "/tmp/reel"]) else {
            Issue.record("not a film")
            return
        }
        #expect(folder.path == "/tmp/reel")
    }
}

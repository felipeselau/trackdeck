import CoreGraphics
import Testing
@testable import TrackdeckSystem

@MainActor @Suite struct MouseEventTests {
    private final class Log {
        var phases: [GestureButtonPhase] = []
        var moves: [[Double]] = []
        var posted: [CGEvent] = []
    }

    private func bench(buttons: Set<Int> = [2, 3]) -> (InputMonitor, Log) {
        let log = Log()
        let monitor = InputMonitor { log.posted.append($0) }
        monitor.gestureButtons = buttons
        monitor.watchesMotion = true
        monitor.onGestureButton = {
            log.phases.append($0)
            return true
        }
        monitor.onMouseMotion = {
            log.moves.append([$0, $1])
            return true
        }
        return (monitor, log)
    }

    private func event(_ type: CGEventType, button: Int = 2, dx: Double = 0, dy: Double = 0, subtype: Int64 = 0) -> CGEvent {
        let event = CGEvent(
            mouseEventSource: nil, mouseType: type, mouseCursorPosition: .zero, mouseButton: CGMouseButton(rawValue: UInt32(button))!
        )!
        event.setIntegerValueField(.mouseEventButtonNumber, value: Int64(button))
        event.setIntegerValueField(.mouseEventSubtype, value: subtype)
        event.setDoubleValueField(.mouseEventDeltaX, value: dx)
        event.setDoubleValueField(.mouseEventDeltaY, value: dy)
        return event
    }

    @Test(arguments: [2, 3]) func aHeldButtonTurnsMovementIntoADrag(_ button: Int) {
        let (monitor, log) = bench()
        #expect(monitor.watch(.otherMouseDown, event(.otherMouseDown, button: button)))
        #expect(monitor.move(event(.otherMouseDragged, button: button, dx: 12, dy: -3)))
        #expect(monitor.watch(.otherMouseUp, event(.otherMouseUp, button: button)))
        #expect(log.phases == [.pressed(button), .released])
        #expect(log.moves == [[12, -3]])
    }

    @Test func buttonsThatWereNotChosenPass() {
        let (monitor, log) = bench()
        #expect(!monitor.watch(.otherMouseDown, event(.otherMouseDown, button: 4)))
        #expect(!monitor.watch(.otherMouseUp, event(.otherMouseUp, button: 4)))
        #expect(!monitor.watch(.leftMouseDown, event(.leftMouseDown, button: 0)))
        #expect(log.phases.isEmpty)
    }

    @Test func aRefusedPressPassesWhole() {
        let (monitor, _) = bench()
        monitor.onGestureButton = { _ in false }
        #expect(!monitor.watch(.otherMouseDown, event(.otherMouseDown)))
        #expect(!monitor.watch(.otherMouseUp, event(.otherMouseUp)))
    }

    @Test func trackpadMovementIsNeverADrag() {
        let (monitor, log) = bench()
        #expect(monitor.watch(.otherMouseDown, event(.otherMouseDown)))
        #expect(!monitor.move(event(.mouseMoved, dx: 50, subtype: MotionOrigin.touchSubtype)))
        #expect(log.moves.isEmpty)
    }

    @Test func stoppingCancelsTheHeldButton() {
        let (monitor, log) = bench()
        #expect(monitor.watch(.otherMouseDown, event(.otherMouseDown)))
        monitor.stop()
        #expect(log.phases == [.pressed(2), .cancelled])
    }

    @Test func theOrdinaryClickComesBackMarkedAsOurs() {
        let (monitor, log) = bench()
        monitor.click(3)
        #expect(log.posted.map(\.type) == [.otherMouseDown, .otherMouseUp])
        for event in log.posted {
            #expect(event.getIntegerValueField(.mouseEventButtonNumber) == 3)
            #expect(event.getIntegerValueField(.eventSourceUserData) == EventMark.trackdeck)
        }
    }
}

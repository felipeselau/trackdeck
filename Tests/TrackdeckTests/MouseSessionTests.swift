import Foundation
import TrackdeckCore
import Testing
@testable import Trackdeck

@MainActor
@Suite(.serialized)
struct MouseSessionTests {
    private func hold(_ bench: Bench, _ button: Int = 2) -> Bool { bench.keys.onGestureButton?(.pressed(button)) ?? false }
    private func letGo(_ bench: Bench) { _ = bench.keys.onGestureButton?(.released) }

    @discardableResult
    private func drag(_ bench: Bench, _ x: Double, _ y: Double) -> Bool {
        (0 ..< 10).map { _ in bench.keys.onMouseMotion?(x, y) ?? false }.last ?? false
    }

    @Test func holdingTheButtonAndDraggingRunsTheAction() {
        let bench = Bench()
        #expect(bench.keys.gestureButtons == [2, 3, 4, 5])
        #expect(hold(bench))
        #expect(bench.keys.isPointerHeld && bench.keys.watchesMotion)
        #expect(drag(bench, 0, -10))
        letGo(bench)
        #expect(bench.performer.actions == [.system(.missionControl)])
        #expect(!bench.keys.isPointerHeld && !bench.keys.watchesMotion)
        #expect(bench.keys.clicks.isEmpty)
    }

    @Test func aPlainClickRunsItsActionOrStaysOrdinary() {
        let bench = Bench()
        bench.model.editMouse { $0.click = .system(.copy) }
        #expect(hold(bench))
        letGo(bench)
        #expect(bench.performer.actions == [.system(.copy)])
        bench.model.editMouse { $0.click = nil }
        for button in [2, 3] {
            #expect(hold(bench, button))
            letGo(bench)
        }
        #expect(bench.performer.actions.count == 1)
        #expect(bench.keys.clicks == [2, 3])
    }

    @Test func aCancelledPressRunsNothingAndFreesThePointer() {
        let bench = Bench()
        #expect(hold(bench))
        _ = bench.keys.onGestureButton?(.cancelled)
        #expect(!bench.keys.isPointerHeld && !bench.keys.watchesMotion)
        #expect(!drag(bench, 10, 0))
        #expect(bench.performer.actions.isEmpty && bench.keys.clicks.isEmpty)
    }

    @Test func aButtonThatNeverComesUpFreesThePointer() {
        let bench = Bench()
        #expect(hold(bench))
        bench.session.press = ButtonPress(button: 2, time: ProcessInfo.processInfo.systemUptime - ButtonPress.longest - 1)
        #expect(!drag(bench, 10, 0))
        #expect(!bench.keys.isPointerHeld)
        #expect(bench.performer.actions.isEmpty)
    }

    @Test func theKeyWorksWithTheMouseToo() {
        let bench = Bench(lifts: false)
        bench.keys.press()
        #expect(bench.keys.onMouseMotion?(1, 0) == false)
        #expect(bench.session.live.source == .trackpad)
        #expect(drag(bench, 10, 0))
        #expect(bench.session.live.source == .mouse)
        #expect(bench.performer.actions == [.system(.desktopRight)])
        bench.keys.release()
        #expect(!bench.keys.isPointerHeld && !bench.keys.watchesMotion)
    }

    @Test func aFingerBringsThePadBack() async {
        let bench = Bench()
        bench.session.live.source = .mouse
        bench.keys.press()
        #expect(await bench.wait { bench.session.live.source == .trackpad })
        bench.keys.release()
    }

    @Test func theKeyCanLeaveTheMouseAlone() {
        let bench = Bench(lifts: false)
        bench.model.editMouse { $0.usesActivationKey = false }
        bench.keys.press()
        #expect(!bench.keys.watchesMotion)
        #expect(!drag(bench, 10, 0))
        bench.keys.release()
    }

    @Test func turnedOffOrRecordingLeavesTheButtonAlone() {
        let bench = Bench()
        bench.session.isRecordingKeys = true
        #expect(bench.keys.gestureButtons.isEmpty)
        bench.session.isRecordingKeys = false
        bench.model.editMouse { $0.isEnabled = false }
        #expect(bench.keys.gestureButtons.isEmpty)
        #expect(!hold(bench))
    }

    @Test func anExcludedAppKeepsItsMouse() {
        let bench = Bench(lifts: false)
        bench.model.editMouse { $0.excludedApps = ["com.example.draw"] }
        #expect(!bench.keys.gestureButtons.isEmpty)
        bench.front.bundleID = "com.example.draw"
        bench.front.onChange?("com.example.draw")
        #expect(bench.keys.gestureButtons.isEmpty)
        #expect(!hold(bench))
        bench.keys.press()
        #expect(bench.session.live.isActive && !bench.keys.watchesMotion)
        #expect(!drag(bench, 10, 0))
        bench.keys.release()
        bench.front.bundleID = "com.example.notes"
        bench.front.onChange?("com.example.notes")
        #expect(hold(bench))
        letGo(bench)
        bench.front.bundleID = "com.example.draw"
        bench.front.onChange?("com.example.draw")
        bench.model.editMouse { $0.excludedApps = [] }
        #expect(!bench.keys.gestureButtons.isEmpty)
    }

    @Test func aMoreSensitiveMouseNeedsLessMovement() {
        let bench = Bench()
        #expect(hold(bench))
        _ = bench.keys.onMouseMotion?(25, 0)
        #expect(bench.performer.actions.isEmpty)
        letGo(bench)
        bench.model.editMouse { $0.sensitivity = 2 }
        #expect(hold(bench))
        _ = bench.keys.onMouseMotion?(25, 0)
        #expect(bench.performer.actions == [.system(.desktopRight)])
        letGo(bench)
    }

    @Test func openingThePadEndsAButtonDrag() {
        let bench = Bench()
        #expect(hold(bench))
        bench.keys.press()
        #expect(bench.session.press == nil && bench.session.live.isActive)
        bench.keys.release()
    }
}

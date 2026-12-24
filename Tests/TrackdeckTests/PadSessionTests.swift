import AppKit
import TrackdeckCore
import Testing
@testable import Trackdeck

@MainActor
@Suite(.serialized)
struct PadSessionTests {
    private let pause = Duration.milliseconds(250)

    @Test func pressingAButtonRunsItsActionOnce() async throws {
        let bench = Bench()
        bench.keys.press()
        #expect(await bench.wait { !bench.performer.actions.isEmpty })
        try await Task.sleep(for: pause)
        #expect(bench.performer.actions == [.system(.mute)])
    }

    @Test func aHyperKeyRunsActions() async {
        let hyper: Set<ActivationKey> = [.leftControl, .leftOption, .leftCommand]
        let bench = Bench()
        bench.model.setPreferences { $0.activationKeys = hyper }
        #expect(bench.keys.activationKeys == hyper)
        bench.keys.press([.leftControl])
        #expect(!bench.session.live.isActive)
        bench.keys.press(hyper)
        #expect(await bench.wait { !bench.performer.actions.isEmpty })
        #expect(bench.performer.actions == [.system(.mute)])
        #expect(hyper.title == "hyper (⌃⌥⌘)")
    }

    @Test func releasingTheKeyInMidTouchRunsNothing() async throws {
        let bench = Bench()
        bench.keys.press()
        #expect(await bench.wait { bench.isFingerDown })
        #expect(bench.keys.isPointerHeld)
        bench.keys.release()
        try await Task.sleep(for: pause)
        #expect(bench.performer.actions.isEmpty)
        #expect(!bench.keys.isPointerHeld)
        #expect(!bench.session.live.isActive)
    }

    @Test func interruptedTouchRunsNothing() async throws {
        let bench = Bench(lifts: false)
        bench.keys.press()
        #expect(await bench.wait { bench.isFingerDown })
        bench.touch.onInterrupted?()
        #expect(bench.session.live.zone == nil)
        #expect(!bench.keys.isPointerHeld)
        bench.session.receive(TouchFrame(time: 5, touches: []), surface: .builtIn)
        try await Task.sleep(for: pause)
        #expect(bench.performer.actions.isEmpty)
    }

    @Test func layoutIsChosenAtActivationAndKeptUntilRelease() async {
        let bench = Bench()
        bench.front.bundleID = "com.example.notes"
        bench.keys.press()
        bench.front.bundleID = nil
        bench.front.onChange?(nil)
        #expect(bench.session.live.layout.name == "Notes")
        #expect(await bench.wait { !bench.performer.actions.isEmpty })
        #expect(bench.performer.actions == [.system(.copy)])
        bench.keys.release()
        bench.keys.press()
        #expect(bench.session.live.layout.name == "Base")
        bench.keys.release()
    }

    @Test(arguments: [NSApplication.didResignActiveNotification, NSWindow.didResignKeyNotification])
    func losingFocusEndsShortcutRecording(_ name: Notification.Name) {
        let bench = Bench()
        bench.session.isRecordingKeys = true
        bench.keys.press()
        #expect(!bench.session.live.isActive)
        bench.keys.release()
        NotificationCenter.default.post(name: name, object: nil)
        bench.keys.press()
        #expect(bench.session.live.isActive)
        bench.keys.release()
    }

    @Test func teachingCapturesOnlyWhileSettingsIsInFront() async {
        let bench = Bench()
        var strokes = 0
        var isKey = false
        bench.session.onStrokeCaptured = { _ in strokes += 1 }
        bench.session.isSettingsKey = { isKey }
        bench.keys.press()
        #expect(await bench.wait { !bench.performer.actions.isEmpty })
        #expect(strokes == 0)
        bench.keys.release()
        isKey = true
        bench.keys.press()
        #expect(bench.session.isCapturing)
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: nil)
        #expect(!bench.session.live.isActive)
        #expect(bench.performer.actions.count == 1)
    }

    @Test func practiceSurvivesAMonitorThatCannotStart() async {
        let bench = Bench(canMonitor: false)
        bench.session.localKeys.onModifiersChanged?([.rightCommand])
        #expect(bench.session.live.isActive)
        bench.session.refreshAccess()
        #expect(bench.session.live.isActive)
        #expect(await bench.wait { bench.session.live.firedButton == 0 })
        #expect(bench.performer.actions.isEmpty)
        bench.keys.canStart = true
        bench.session.refreshAccess()
        #expect(!bench.session.live.isActive)
        #expect(bench.session.status == .ready)
    }
}

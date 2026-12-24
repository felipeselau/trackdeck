import Carbon.HIToolbox
import CoreGraphics
import Foundation
import TrackdeckCore
import Testing
@testable import TrackdeckSystem

private let planner = ActionPlanner(keyboard: .american)

private func strokes(_ effect: Effect?) -> [KeyStroke] {
    guard case .events(let events) = effect else { return [] }
    return events.compactMap { if case .key(let stroke) = $0 { stroke } else { nil } }
}

@Suite struct ActionPlannerTests {
    @Test(arguments: SystemAction.allCases) func everySystemActionDoesSomething(_ action: SystemAction) {
        let effect = planner.plan(.system(action))
        #expect(effect != nil)
        #expect(effect != .events([]))
    }

    @Test(arguments: [
        (.copy, 8, .maskCommand), (.paste, 9, .maskCommand), (.cut, 7, .maskCommand),
        (.redo, 6, [.maskCommand, .maskShift]), (.reopenTab, 17, [.maskCommand, .maskShift]),
        (.nextTab, 48, .maskControl), (.previousTab, 48, [.maskControl, .maskShift]),
        (.back, 33, .maskCommand), (.fullScreen, 3, [.maskControl, .maskCommand]),
        (.desktopLeft, 123, [.maskControl, .maskSecondaryFn, .maskNumericPad]),
        (.seekForward, 124, [.maskSecondaryFn, .maskNumericPad]),
        (.screenshotArea, 21, [.maskCommand, .maskShift]),
    ] as [(SystemAction, UInt16, CGEventFlags)])
    func shortcutsCarryExactlyTheirOwnModifiers(_ action: SystemAction, _ keyCode: UInt16, _ flags: CGEventFlags) {
        let stroke = strokes(planner.plan(.system(action))).first
        #expect(stroke?.keyCode == keyCode)
        #expect(stroke?.flags == flags)
    }

    @Test func appSwitchingNeverPressesCommandTab() {
        #expect(planner.plan(.system(.nextApp)) == .switchApp(steps: 1))
        #expect(planner.plan(.switchApps, steps: -2) == [.switchApp(steps: -2)])
    }

    @Test func slidersScaleWithSteps() {
        #expect(planner.plan(.volume, steps: 3) == [.changeLevel(.volume, steps: 3, size: 1.0 / 16)])
        #expect(planner.plan(.scroll, steps: -2) == [.events([.scroll(-80)])])
        #expect(strokes(planner.plan(.switchTabs, steps: 2).first).count == 2)
        #expect(strokes(planner.plan(.undoRedo, steps: -1).first) == [KeyStroke(6, .maskCommand)])
        #expect(planner.plan(.zoom, steps: 0).isEmpty)
        #expect(strokes(planner.plan(.zoom, steps: .min).first).count == ActionPlanner.maximumRepeats)
    }

    @Test func customSlidersRepeatKeysButOpenThingsOnce() {
        let slider = SliderFunction.custom(up: .system(.volumeUp), down: .openLink("https://example.com"))
        #expect(planner.plan(slider, steps: 4) == [.changeLevel(.volume, steps: 4, size: 1.0 / 16)])
        #expect(planner.plan(slider, steps: -4).count == 1)
        #expect(planner.plan(.custom(up: .none, down: .none), steps: 1).isEmpty)
    }

    @Test func ignoresEmptyOrUnusableActions() {
        #expect(planner.plan(.none) == nil)
        #expect(planner.plan(.typeText("")) == nil)
        #expect(planner.plan(.runShortcut(name: "  ")) == nil)
        #expect(planner.plan(.openFile(path: "relative/file")) == nil)
        #expect(planner.plan(.keystroke(KeyCombo(keyCode: 55, modifiers: [], label: ""))) == nil)
        #expect(planner.plan(.keystroke(KeyCombo(keyCode: 900, modifiers: [], label: ""))) == nil)
    }

    @Test func shortcutNamesStayOneArgument() {
        #expect(planner.plan(.runShortcut(name: "--help; rm $(x)")) == .runShortcut(arguments: ["run", "--", "--help; rm $(x)"]))
    }
}

@Suite struct LinkPolicyTests {
    @Test(arguments: ["https://example.com/a?b=c", "http://localhost:3000", "mailto:a@example.com", "spotify:track:1"])
    func opensSensibleLinks(_ link: String) {
        #expect(LinkPolicy.url(from: link)?.absoluteString == link)
    }

    @Test func completesBareAddresses() {
        #expect(LinkPolicy.url(from: " example.com/path ")?.absoluteString == "https://example.com/path")
        #expect(LinkPolicy.url(from: "localhost:3000")?.absoluteString == "http://localhost:3000")
    }

    @Test(arguments: [
        "", "file:///etc/passwd", "javascript:alert(1)", "x-apple.systempreferences:com.apple.preference",
        "shortcuts://run-shortcut?name=x", "data:text/html,x", "https://", "just words", "example.com\nfile:///x",
    ])
    func refusesEverythingElse(_ link: String) {
        #expect(LinkPolicy.url(from: link) == nil)
    }
}

@Suite struct TextChunkerTests {
    @Test func splitsWithoutBreakingCharacters() {
        let text = String(repeating: "a", count: 19) + "👩‍👩‍👧‍👦é" + String(repeating: "ção ", count: 20)
        let chunks = TextChunker.events(for: text).compactMap { if case .text(let chunk) = $0 { chunk } else { nil } }
        #expect(chunks.joined() == text)
        #expect(chunks.allSatisfy { $0.utf16.count <= TextChunker.limit })
        #expect(chunks.map(\.count).reduce(0, +) == text.count)
    }

    @Test func returnsAndTabsArePressed() {
        let events = TextChunker.events(for: "a\r\nb\tc")
        #expect(events.filter { $0 == .key(KeyStroke(36)) }.count == 1)
        #expect(events.filter { $0 == .key(KeyStroke(48)) }.count == 1)
    }
}

@MainActor @Suite struct EventPosterTests {
    private let poster = EventPoster()

    @Test func everyEventIsMarkedAndCarriesOnlyItsOwnFlags() {
        let stroke = KeyStroke(8, .maskCommand)
        let keys = poster.build(.key(stroke))
        #expect(keys.map(\.type) == [.keyDown, .keyUp])
        #expect(keys.allSatisfy { $0.flags == .maskCommand })
        let scroll = poster.build(.scroll(-40))
        #expect(scroll.first?.getIntegerValueField(.scrollWheelEventPointDeltaAxis1) == -40)
        #expect(scroll.first?.flags == [])
        let media = poster.build(.media(16))
        #expect(media.count == 2)
        for event in keys + scroll + media + poster.build(.text("olá")) {
            #expect(event.getIntegerValueField(.eventSourceUserData) == EventMark.trackdeck)
        }
    }

    @Test func textTravelsAsUnicode() {
        let event = poster.build(.text("olá 👋")).first
        var length = 0
        var units = [UniChar](repeating: 0, count: 32)
        event?.keyboardGetUnicodeString(maxStringLength: 32, actualStringLength: &length, unicodeString: &units)
        #expect(String(utf16CodeUnits: units, count: length) == "olá 👋")
        #expect(event?.flags == [])
    }
}

@MainActor private final class MutedVolume: LevelControl {
    var level = 0.5
    func read() -> Double? { 0 }
    func stored() -> Double? { level }
    func write(_ value: Double) { level = value }
}

@MainActor @Suite struct LevelChangerTests {
    @Test func steppingWhileMutedStartsFromTheStoredLevel() {
        let volume = MutedVolume()
        var levels = LevelChanger()
        levels.change(.volume, on: volume, steps: 1, size: 0.125, now: 0)
        #expect(volume.level == 0.625)
        levels.change(.volume, on: volume, steps: -1, size: 0.125, now: 5)
        #expect(volume.level == 0.5)
    }
}

@MainActor @Suite struct KeyboardMapCacheTests {
    @Test func readsTheLayoutOnceUntilItChanges() {
        let center = NotificationCenter()
        var reads = 0
        let cache = KeyboardMapCache(center: center) {
            reads += 1
            return ["c": .init(keyCode: UInt16(reads), needsShift: false)]
        }
        #expect(cache.map.stroke("c", []).keyCode == 1)
        #expect(cache.map.stroke("c", []).keyCode == 1)
        center.post(name: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil)
        #expect(cache.map.stroke("c", []).keyCode == 2)
    }
}

@Suite struct SteppingTests {
    @Test func levelsKeepMovingOnDevicesThatRound() {
        var stepper = LevelStepper()
        var level = 0.5
        for tick in 0..<8 {
            let next = stepper.next(from: level, steps: 1, size: 1.0 / 32, now: Double(tick) / 10)
            level = (next * 16).rounded(.down) / 16
        }
        #expect(level == 0.75)
    }

    @Test func levelsStayInRangeAndFollowOutsideChanges() {
        var stepper = LevelStepper()
        #expect(stepper.next(from: 0.95, steps: 3, size: 0.0625, now: 0) == 1)
        #expect(stepper.next(from: 0.2, steps: -1, size: 0.1, now: 0.1).isApproximately(0.1))
        #expect(stepper.next(from: 0.05, steps: -3, size: 0.1, now: 9) == 0)
    }

    @Test func appsAdvanceThroughAFrozenOrder() {
        var cycle = AppCycle()
        #expect(cycle.target(steps: 1, recency: [1, 2, 3], now: 0) == 2)
        #expect(cycle.target(steps: 1, recency: [2, 1, 3], now: 0.5) == 3)
        #expect(cycle.target(steps: 1, recency: [3, 2, 1], now: 1) == 1)
        #expect(cycle.target(steps: -1, recency: [1, 3, 2], now: 1.2) == 3)
        #expect(cycle.target(steps: 1, recency: [3, 1, 2], now: 9) == 1)
        #expect(cycle.target(steps: 1, recency: [3], now: 20) == nil)
    }
}

@MainActor @Suite struct ReadOnlySystemTests {
    @Test func levelsAreReadableOrAbsent() {
        let runner = ActionRunner()
        for function in SliderFunction.builtIns {
            if let level = runner.level(of: function) { #expect((0...1).contains(level)) }
        }
        #expect(runner.level(of: .scroll) == nil)
        runner.run(.none)
        runner.step(.volume, by: 0)
    }

    @Test func theCurrentKeyboardLayoutCanTypeLetters() {
        let codes = LayoutReader.codes()
        #expect(codes["c"] != nil && codes["z"] != nil)
        let hotKeys = SystemHotKey.allCases.map { KeyboardMapCache().map.hotKey($0) }
        #expect(hotKeys.allSatisfy { $0.keyCode < 128 })
    }
}

private extension Double {
    func isApproximately(_ other: Double) -> Bool { abs(self - other) < 1e-9 }
}

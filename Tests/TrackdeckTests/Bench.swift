import Foundation
import TrackdeckCore
import TrackdeckSystem
@testable import Trackdeck

@MainActor
final class RecordingPerformer: PadPerformer {
    private(set) var actions: [PadAction] = []
    func run(_ action: PadAction) { actions.append(action) }
    func step(_ function: SliderFunction, by steps: Int) {}
    func level(of function: SliderFunction) -> Double? { nil }
}

@MainActor
final class StubKeys: KeyMonitor {
    var onModifiersChanged: ((Set<ActivationKey>) -> Void)?
    var onOrdinaryKey: (() -> Void)?
    var shouldSwallowClick: (() -> Bool)?
    var isPadOpen: (() -> Bool)?
    var activationKeys: Set<ActivationKey> = []
    var isPointerHeld = false
    var gestureButtons: Set<Int> = []
    var onGestureButton: ((GestureButtonPhase) -> Bool)?
    var onMouseMotion: ((Double, Double) -> Bool)?
    var watchesMotion = false
    private(set) var clicks: [Int] = []
    func click(_ button: Int) { clicks.append(button) }
    var canStart = true
    func start() -> Bool { canStart }
    func stop() { isPointerHeld = false }

    func press(_ held: Set<ActivationKey> = [.rightCommand]) { onModifiersChanged?(held) }
    func release() { onModifiersChanged?([]) }
}

@MainActor
final class StubFrontApp: FrontAppSource {
    var bundleID: String?
    var onChange: ((String?) -> Void)?
}

@MainActor
final class Bench {
    let performer = RecordingPerformer()
    let keys = StubKeys()
    let front = StubFrontApp()
    let touch: ScriptedTouchSource
    let model: SettingsModel
    let session: PadSession

    init(lifts: Bool = true, canMonitor: Bool = true, configuration: Configuration? = nil) {
        touch = ScriptedTouchSource(frames: Self.press(lifts: lifts), loops: false)
        model = SettingsModel(store: nil, fallback: configuration ?? Self.configuration)
        keys.canStart = canMonitor
        session = PadSession(
            model: model, performer: performer, touch: touch, monitor: keys, frontmost: front,
            indicator: nil, isAccessGranted: { true }, tick: {}
        )
        session.isWindowFront = { false }
        session.refreshAccess()
    }

    static var configuration: Configuration {
        var app = PadLayout(name: "Notes", bundleID: "com.example.notes")
        app.buttons = [PadButton(action: .system(.copy))]
        return Configuration(
            base: PadLayout(name: "Base", buttons: [PadButton(action: .system(.mute))]), appLayouts: [app]
        )
    }

    static func press(lifts: Bool) -> [TouchFrame] {
        let finger = Touch(id: 1, position: PadPoint(x: 0.5, y: 0.9))
        let resting = (1 ... 8).map { TouchFrame(time: Double($0) * 0.02, touches: [finger]) }
        return [TouchFrame(time: 0, touches: [])] + resting + (lifts ? [TouchFrame(time: 0.2, touches: [])] : [])
    }

    func wait(until condition: () -> Bool) async -> Bool {
        for _ in 0 ..< 200 {
            if condition() { return true }
            try? await Task.sleep(for: .milliseconds(10))
        }
        return false
    }

    var isFingerDown: Bool { session.live.zone == .button(0) }
}

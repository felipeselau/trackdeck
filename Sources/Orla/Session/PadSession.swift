import AppKit
import Observation
import OrlaCore
import OrlaSystem

@MainActor
@Observable
final class PadSession {
    let live: PadLive
    var status = PadStatus.needsPermission
    private(set) var currentLayoutName: String

    @ObservationIgnored let model: SettingsModel
    @ObservationIgnored var previewLayoutID: UUID?
    @ObservationIgnored var mirrorsInWindow = false
    @ObservationIgnored var onStrokeCaptured: ((Stroke) -> Void)?
    @ObservationIgnored var isRecordingKeys = false {
        didSet { if isRecordingKeys { end() } }
    }

    @ObservationIgnored let performer: PadPerformer
    @ObservationIgnored let practice = PracticePerformer()
    @ObservationIgnored let touch: TouchSource
    @ObservationIgnored let monitor: InputMonitor?
    @ObservationIgnored let frontmost: FrontmostApp?
    @ObservationIgnored let tick: () -> Void
    @ObservationIgnored let indicator: PadIndicator?
    @ObservationIgnored let localKeys = LocalKeys()
    @ObservationIgnored var tracker: ActivationTracker
    @ObservationIgnored var engine: GestureEngine
    @ObservationIgnored var recognizer: StrokeRecognizer
    @ObservationIgnored var isMonitoring = false
    @ObservationIgnored var permissionTimer: Timer?
    @ObservationIgnored var hasTouchProblem = false
    @ObservationIgnored var needsLift = false

    init(
        model: SettingsModel, performer: PadPerformer, touch: TouchSource, monitor: InputMonitor?,
        frontmost: FrontmostApp?, indicator: PadIndicator?, tick: @escaping () -> Void
    ) {
        self.model = model
        self.performer = performer
        self.touch = touch
        self.monitor = monitor
        self.frontmost = frontmost
        self.indicator = indicator
        self.tick = tick
        let layout = model.configuration.layout(forBundleID: frontmost?.bundleID)
        live = PadLive(layout: layout)
        currentLayoutName = layout.displayName
        tracker = ActivationTracker(keys: model.preferences.activationKeys)
        engine = GestureEngine(layout: layout, surface: .builtIn, sensitivity: model.preferences.sensitivity)
        recognizer = StrokeRecognizer(shapes: layout.shapes, surface: .builtIn)
        connect()
    }

    var activePerformer: PadPerformer { monitor != nil && !isMonitoring ? practice : performer }

    func shutDown() {
        permissionTimer?.invalidate()
        end()
        monitor?.stop()
        localKeys.stop()
        model.flush()
    }

    func begin() {
        guard !live.isActive else { return }
        live.clean()
        live.layout = layoutForNow()
        currentLayoutName = live.layout.displayName
        prepareEngine()
        needsLift = true
        live.isActive = true
        if !(mirrorsInWindow && NSApp.isActive) { indicator?.show(live, preferences: model.preferences) }
        do {
            try touch.start()
            hasTouchProblem = false
        } catch {
            hasTouchProblem = true
        }
        if monitor != nil { setStatus(isGranted: Accessibility.isGranted) }
    }

    func end() {
        guard live.isActive else { return }
        touch.stop()
        let hadOutcome = live.outcome != nil
        _ = engine.cancel()
        monitor?.isPointerHeld = false
        live.isActive = false
        live.zone = nil
        if !hadOutcome { live.clean() }
        indicator?.hide(afterOutcome: hadOutcome)
        refreshLayoutName()
    }

    func interrupt() {
        _ = engine.cancel()
        monitor?.isPointerHeld = false
        needsLift = true
        live.clean()
    }

    func refreshLayoutName() {
        guard !live.isActive else { return }
        let name = layoutForNow().displayName
        if currentLayoutName != name { currentLayoutName = name }
    }

    func prepareEngine() {
        engine = GestureEngine(layout: live.layout, surface: live.surface, sensitivity: model.preferences.sensitivity)
        recognizer = StrokeRecognizer(shapes: live.layout.shapes, surface: live.surface)
    }

    private func layoutForNow() -> PadLayout {
        if NSApp.isActive, let previewLayoutID, let preview = model.layout(previewLayoutID) { return preview }
        return model.configuration.layout(forBundleID: frontmost?.bundleID)
    }
}

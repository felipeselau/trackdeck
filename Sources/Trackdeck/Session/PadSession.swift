import AppKit
import Observation
import TrackdeckCore
import TrackdeckSystem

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
    @ObservationIgnored var isWindowFront: () -> Bool = { NSApplication.shared.isActive }
    @ObservationIgnored var isSettingsKey: () -> Bool = { false }
    @ObservationIgnored let isAccessGranted: @MainActor () -> Bool
    @ObservationIgnored private(set) var isCapturing = false
    @ObservationIgnored private var focusObservers: [NSObjectProtocol] = []
    @ObservationIgnored var isRecordingKeys = false {
        didSet {
            if isRecordingKeys {
                end()
                cancelPress()
            }
            shareActivationKeys()
        }
    }

    @ObservationIgnored let performer: PadPerformer
    @ObservationIgnored let practice = PracticePerformer()
    @ObservationIgnored let touch: TouchSource
    @ObservationIgnored let monitor: KeyMonitor?
    @ObservationIgnored let frontmost: FrontAppSource?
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
    @ObservationIgnored var drag: DragEngine?
    @ObservationIgnored var press: ButtonPress?

    init(
        model: SettingsModel, performer: PadPerformer, touch: TouchSource, monitor: KeyMonitor?,
        frontmost: FrontAppSource?, indicator: PadIndicator?,
        isAccessGranted: @escaping @MainActor () -> Bool = { Accessibility.isGranted }, tick: @escaping () -> Void
    ) {
        self.model = model
        self.performer = performer
        self.touch = touch
        self.monitor = monitor
        self.frontmost = frontmost
        self.indicator = indicator
        self.tick = tick
        self.isAccessGranted = isAccessGranted
        let layout = model.configuration.layout(forBundleID: frontmost?.bundleID)
        live = PadLive(layout: layout)
        currentLayoutName = layout.displayName
        tracker = ActivationTracker(keys: model.preferences.activationKeys)
        engine = GestureEngine(layout: layout, surface: .builtIn, sensitivity: model.preferences.sensitivity)
        recognizer = StrokeRecognizer(shapes: layout.shapes, surface: .builtIn)
        connect()
        watchFocus()
    }

    deinit { focusObservers.forEach(NotificationCenter.default.removeObserver) }

    var activePerformer: PadPerformer { monitor != nil && !isMonitoring ? practice : performer }

    func shutDown() {
        permissionTimer?.invalidate()
        cancelPress()
        end()
        model.commitPendingEdit()
        monitor?.stop()
        localKeys.stop()
        model.flush()
    }

    func begin() {
        guard !live.isActive else { return }
        cancelPress()
        live.clean()
        isCapturing = onStrokeCaptured != nil && isSettingsKey()
        live.layout = layoutForNow()
        currentLayoutName = live.layout.displayName
        prepareEngine()
        needsLift = true
        live.isActive = true
        if live.source == .mouse || !(mirrorsInWindow && isWindowFront()) { indicator?.show(live, preferences: model.preferences) }
        readLevels()
        do {
            try touch.start()
            hasTouchProblem = false
        } catch {
            hasTouchProblem = true
        }
        watchMouse()
        if monitor != nil { setStatus(isGranted: isAccessGranted()) }
    }

    func end() {
        guard live.isActive else { return }
        touch.stop()
        let hadOutcome = live.outcome != nil
        _ = engine.cancel()
        monitor?.isPointerHeld = false
        stopWatchingMouse()
        live.isActive = false
        live.zone = nil
        isCapturing = false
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

    func shareActivationKeys() {
        let keys = isRecordingKeys ? [] : model.preferences.activationKeys
        monitor?.activationKeys = keys
        localKeys.activationKeys = keys
        shareGestureButtons()
    }

    func prepareEngine() {
        engine = GestureEngine(layout: live.layout, surface: live.surface, sensitivity: model.preferences.sensitivity)
        recognizer = StrokeRecognizer(shapes: live.layout.shapes, surface: live.surface)
    }

    private func watchFocus() {
        for name in [NSApplication.didResignActiveNotification, NSWindow.didResignKeyNotification] {
            focusObservers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] _ in
                MainActor.assumeIsolated { self?.loseFocus() }
            })
        }
    }

    private func loseFocus() {
        isRecordingKeys = false
        if isCapturing { end() }
    }

    private func layoutForNow() -> PadLayout {
        if isWindowFront(), let previewLayoutID, let preview = model.layout(previewLayoutID) { return preview }
        return model.configuration.layout(forBundleID: frontmost?.bundleID)
    }
}

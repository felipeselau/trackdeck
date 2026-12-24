import Foundation
import TrackdeckCore
import TrackdeckSystem

extension PadSession {
    func start() {
        guard monitor != nil else {
            status = .ready
            return
        }
        refreshAccess()
        let timer = Timer(timeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshAccess() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        permissionTimer = timer
    }

    func refreshAccess() {
        guard let monitor else { return }
        let isGranted = isAccessGranted()
        let shouldMonitor = isGranted && model.preferences.isEnabled
        if shouldMonitor {
            let hasStarted = monitor.start()
            if hasStarted != isMonitoring { end() }
            isMonitoring = hasStarted
        } else if isMonitoring {
            end()
            monitor.stop()
            isMonitoring = false
        }
        if isMonitoring { localKeys.stop() } else { localKeys.start() }
        setStatus(isGranted: isGranted)
    }

    func setStatus(isGranted: Bool) {
        let next: PadStatus
        if !isGranted {
            next = .needsPermission
        } else if !model.preferences.isEnabled {
            next = .off
        } else if !isMonitoring {
            next = .inputUnavailable
        } else {
            next = hasTouchProblem && !model.configuration.mouse.opensWithKey ? .noTrackpad : .ready
        }
        if status != next { status = next }
    }

    func connect() {
        touch.onFrame = { [weak self] in self?.receive($0, surface: $1) }
        touch.onInterrupted = { [weak self] in self?.interrupt() }
        monitor?.onModifiersChanged = { [weak self] in self?.modifiersChanged($0) }
        monitor?.onOrdinaryKey = { [weak self] in self?.ordinaryKey() }
        monitor?.shouldSwallowClick = { [weak self] in self?.swallowsClick ?? false }
        monitor?.isPadOpen = { [weak self] in self?.live.isActive ?? false }
        monitor?.onGestureButton = { [weak self] in self?.gestureButton($0) ?? false }
        monitor?.onMouseMotion = { [weak self] in self?.mouseMoved(right: $0, down: $1) ?? false }
        shareActivationKeys()
        localKeys.onModifiersChanged = { [weak self] in self?.modifiersChanged($0) }
        localKeys.onOrdinaryKey = { [weak self] in self?.ordinaryKey() }
        frontmost?.onChange = { [weak self] _ in
            self?.shareGestureButtons()
            self?.refreshLayoutName()
        }
        model.onChange = { [weak self] in self?.configurationChanged(from: $0, to: $1) }
    }

    private var swallowsClick: Bool {
        if isCapturing { return !live.stroke.isEmpty }
        return engine.shouldSwallowClick(at: ProcessInfo.processInfo.systemUptime)
    }

    private func modifiersChanged(_ held: Set<ActivationKey>) {
        guard !isRecordingKeys else { return }
        apply(tracker.modifiersChanged(held))
    }

    private func ordinaryKey() {
        guard !isRecordingKeys else { return }
        apply(tracker.ordinaryKeyPressed())
    }

    private func apply(_ change: ActivationTracker.Change?) {
        switch change {
        case .activated: begin()
        case .deactivated: end()
        case nil: break
        }
    }

    private func configurationChanged(from old: Configuration, to new: Configuration) {
        if old.preferences.activationKeys != new.preferences.activationKeys {
            end()
            tracker = ActivationTracker(keys: new.preferences.activationKeys)
            shareActivationKeys()
        }
        if old.mouse != new.mouse {
            cancelPress()
            shareGestureButtons()
        }
        if old.preferences.isEnabled != new.preferences.isEnabled { refreshAccess() }
        refreshLayoutName()
    }
}

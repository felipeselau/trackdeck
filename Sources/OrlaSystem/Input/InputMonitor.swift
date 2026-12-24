import AppKit
import OrlaCore

@MainActor
public final class InputMonitor {
    public var onModifiersChanged: ((Set<ActivationKey>) -> Void)?
    public var onOrdinaryKey: (() -> Void)?
    public var shouldSwallowClick: (() -> Bool)?

    private let pointer: PointerHold
    private var watchTap: EventTap?
    private var keyTap: EventTap?
    private var motionTap: EventTap?
    private var modifiers = ModifierDecoder()
    private var clicks = ClickPairing()
    private var health: Timer?
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []

    public init() {
        pointer = PointerHold()
        pointer.onExpire = { [weak self] in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.syncMotionTap() } }
        }
        observe(NotificationCenter.default, NSApplication.willTerminateNotification) { $0.stop() }
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [
            NSWorkspace.willSleepNotification, NSWorkspace.screensDidSleepNotification,
            NSWorkspace.sessionDidResignActiveNotification,
        ] {
            observe(workspace, name) { $0.standDown() }
        }
        observe(DistributedNotificationCenter.default(), Notification.Name("com.apple.accessibility.api")) { monitor in
            monitor.checkHealth()
            Task { [weak monitor] in
                try? await Task.sleep(for: .milliseconds(300))
                monitor?.checkHealth()
            }
        }
    }

    deinit {
        observers.forEach { $0.0.removeObserver($0.1) }
        pointer.release()
        health?.invalidate()
        let taps = [watchTap, keyTap, motionTap]
        MainActor.assumeIsolated { taps.forEach { $0?.invalidate() } }
    }

    public var isPointerHeld: Bool {
        get { pointer.isHeld }
        set {
            if newValue, watchTap != nil { pointer.hold() } else { pointer.release() }
            syncMotionTap()
        }
    }

    public func start() -> Bool {
        if watchTap != nil { return true }
        guard Accessibility.isGranted else { return false }
        let interrupted: () -> Void = { [weak self] in self?.tapInterrupted() }
        watchTap = EventTap(
            [.flagsChanged, .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp, .otherMouseDown, .otherMouseUp],
            at: .cgSessionEventTap, onInterrupted: interrupted
        ) { [weak self] type, event in self?.watch(type, event) ?? false }
        keyTap = EventTap([.keyDown], at: .cgSessionEventTap, onInterrupted: interrupted) { [weak self] _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.onOrdinaryKey?() } }
            return false
        }
        motionTap = makeMotionTap(at: .cghidEventTap, interrupted) ?? makeMotionTap(at: .cgSessionEventTap, interrupted)
        guard let watchTap, keyTap != nil, motionTap != nil else {
            stop()
            return false
        }
        watchTap.isEnabled = true
        startHealthChecks()
        return true
    }

    private func makeMotionTap(at location: CGEventTapLocation, _ interrupted: @escaping () -> Void) -> EventTap? {
        EventTap(
            [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged],
            at: location, onInterrupted: interrupted
        ) { [weak self] _, event in self?.holdStill(event) ?? false }
    }

    public func stop() {
        pointer.release()
        health?.invalidate()
        health = nil
        for tap in [watchTap, keyTap, motionTap] {
            tap?.isEnabled = false
            tap?.invalidate()
        }
        watchTap = nil
        keyTap = nil
        motionTap = nil
        clicks = ClickPairing()
        _ = modifiers.reset()
    }

    private func watch(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        switch type {
        case .flagsChanged:
            let keyCode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
            publish(modifiers.update(flags: event.flags, keyCode: keyCode))
            return false
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return clicks.shouldSwallow(.down, button: button) { shouldSwallowClick?() ?? false }
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            return clicks.shouldSwallow(.up, button: button) { false }
        default:
            return false
        }
    }

    private func holdStill(_ event: CGEvent) -> Bool {
        guard pointer.isHeld else {
            syncMotionTap()
            return false
        }
        pointer.correct(event.location)
        return true
    }

    private func publish(_ held: Set<ActivationKey>?) {
        guard let held else { return }
        keyTap?.isEnabled = !held.isEmpty
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.onModifiersChanged?(held) }
        }
    }

    private func syncMotionTap() {
        motionTap?.isEnabled = pointer.isHeld
    }

    private func tapInterrupted() {
        pointer.release()
        syncMotionTap()
        checkHealth()
    }

    private func standDown() {
        pointer.release()
        syncMotionTap()
        publish(modifiers.reset())
    }

    private func startHealthChecks() {
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkHealth() }
        }
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .common)
        health = timer
    }

    private func checkHealth() {
        guard watchTap != nil else { return }
        guard Accessibility.isGranted else {
            let released = modifiers.reset()
            stop()
            publish(released)
            return
        }
        guard !modifiers.held.isEmpty else { return }
        publish(modifiers.dropReleased(flags: CGEventSource.flagsState(.hidSystemState)) {
            CGEventSource.keyState(.hidSystemState, key: $0)
        })
    }

    private func observe(
        _ center: NotificationCenter, _ name: Notification.Name, _ action: @escaping @MainActor (InputMonitor) -> Void
    ) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { if let self { action(self) } }
        }
        observers.append((center, token))
    }
}

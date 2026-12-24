import AppKit
import TrackdeckCore

public enum GestureButtonPhase: Equatable, Sendable { case pressed(Int), released, cancelled }

@MainActor
public final class InputMonitor {
    public var onModifiersChanged: ((Set<ActivationKey>) -> Void)?
    public var onOrdinaryKey: (() -> Void)?
    public var shouldSwallowClick: (() -> Bool)?
    public var isPadOpen: (() -> Bool)?
    public var onGestureButton: ((GestureButtonPhase) -> Bool)?
    public var onMouseMotion: ((Double, Double) -> Bool)?
    public var gestureButtons: Set<Int> = []
    public var watchesMotion = false {
        didSet {
            guard watchesMotion != oldValue else { return }
            watchingSince = ProcessInfo.processInfo.systemUptime
            syncMotionTap()
        }
    }
    public var activationKeys: Set<ActivationKey> = [] {
        didSet {
            let kept = pressed.intersection(activationKeys)
            if kept != pressed {
                pressed = kept
                publish(modifiers.held)
            } else {
                syncKeyTap()
            }
        }
    }

    private let pointer: PointerHold
    private var watchTap: EventTap?
    private var keyTap: EventTap?
    private var motionTap: EventTap?
    private var modifiers = ModifierDecoder()
    private var pressed: Set<ActivationKey> = []
    private var clicks = ClickPairing()
    private var heldGesture: Int64?
    private var watchingSince = -TimeInterval.infinity
    private var health: Timer?
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []

    private let post: (CGEvent) -> Void

    public convenience init() { self.init { $0.post(tap: .cgSessionEventTap) } }

    init(post: @escaping (CGEvent) -> Void) {
        self.post = post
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
        keyTap = EventTap([.keyDown, .keyUp], at: .cgSessionEventTap, onInterrupted: interrupted) { [weak self] type, event in
            self?.key(type, event) ?? false
        }
        motionTap = makeMotionTap(at: .cghidEventTap, interrupted) ?? makeMotionTap(at: .cgSessionEventTap, interrupted)
        guard let watchTap, keyTap != nil, motionTap != nil else {
            stop()
            return false
        }
        watchTap.isEnabled = true
        syncKeyTap()
        startHealthChecks()
        return true
    }

    private func makeMotionTap(at location: CGEventTapLocation, _ interrupted: @escaping () -> Void) -> EventTap? {
        EventTap(
            [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged],
            at: location, onInterrupted: interrupted
        ) { [weak self] _, event in self?.move(event) ?? false }
    }

    public func stop() {
        pointer.release()
        cancelGesture()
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
        pressed = []
    }

    func watch(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let button = event.getIntegerValueField(.mouseEventButtonNumber)
        switch type {
        case .flagsChanged:
            let keyCode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
            publish(modifiers.update(flags: event.flags, keyCode: keyCode))
            return false
        case .otherMouseDown where gestureButtons.contains(Int(button)) && onGestureButton?(.pressed(Int(button))) == true:
            heldGesture = button
            return clicks.shouldSwallow(.down, button: button) { true }
        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            return clicks.shouldSwallow(.down, button: button) { shouldSwallowClick?() ?? false } || clean(event)
        case .leftMouseUp, .rightMouseUp, .otherMouseUp:
            if heldGesture == button {
                heldGesture = nil
                _ = onGestureButton?(.released)
            }
            return clicks.shouldSwallow(.up, button: button) { false } || clean(event)
        default:
            return false
        }
    }

    private func clean(_ event: CGEvent) -> Bool {
        if isPadOpen?() == true { event.flags = ModifierDecoder.removing(activationKeys, from: event.flags) }
        return false
    }

    private func key(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let keyCode = UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
        if let key = ActivationKey.functionRowKey(keyCode), activationKeys.contains(key) {
            let previous = pressed
            if type == .keyDown { pressed.insert(key) } else { pressed.remove(key) }
            if pressed != previous { publish(modifiers.held) }
            return true
        }
        guard type == .keyDown, !(modifiers.held.isEmpty && pressed.isEmpty) else { return false }
        DispatchQueue.main.async { [weak self] in MainActor.assumeIsolated { self?.onOrdinaryKey?() } }
        return false
    }

    public func click(_ button: Int) {
        guard let location = CGEvent(source: nil)?.location, let number = CGMouseButton(rawValue: UInt32(button)) else { return }
        for type in [CGEventType.otherMouseDown, .otherMouseUp] {
            let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: location, mouseButton: number)
            event?.setIntegerValueField(.mouseEventButtonNumber, value: Int64(button))
            event?.setIntegerValueField(.mouseEventClickState, value: 1)
            event?.setIntegerValueField(.eventSourceUserData, value: EventMark.trackdeck)
            if let event { post(event) }
        }
    }

    private func cancelGesture() {
        guard heldGesture != nil else { return }
        heldGesture = nil
        _ = onGestureButton?(.cancelled)
    }

    func move(_ event: CGEvent) -> Bool {
        let origin = MotionOrigin(watchingSince: watchingSince, isButtonHeld: heldGesture != nil)
        guard watchesMotion, origin.isMouse(
            subtype: event.getIntegerValueField(.mouseEventSubtype), lastTouch: PadActivity.shared.lastTouch,
            now: ProcessInfo.processInfo.systemUptime
        ) else { return holdStill(event) }
        let dx = event.getDoubleValueField(.mouseEventDeltaX)
        let dy = event.getDoubleValueField(.mouseEventDeltaY)
        guard onMouseMotion?(dx, dy) == true else { return holdStill(event) }
        pointer.correct(event.location)
        return true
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
        guard let held = held?.union(pressed) else { return }
        syncKeyTap()
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.onModifiersChanged?(held) }
        }
    }

    private func syncKeyTap() {
        keyTap?.isEnabled = !modifiers.held.isEmpty || !activationKeys.isDisjoint(with: ActivationKey.functionRow)
    }

    private func syncMotionTap() {
        motionTap?.isEnabled = pointer.isHeld || watchesMotion
    }

    private func tapInterrupted() {
        pointer.release()
        cancelGesture()
        syncMotionTap()
        checkHealth()
    }

    private func standDown() {
        pointer.release()
        cancelGesture()
        syncMotionTap()
        let hadKeys = !pressed.isEmpty
        pressed = []
        publish(modifiers.reset() ?? (hadKeys ? [] : nil))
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
            let hadKeys = !pressed.isEmpty
            let released = modifiers.reset() ?? (hadKeys ? [] : nil)
            stop()
            publish(released)
            return
        }
        let down = pressed.filter { $0.functionRowCode.map { CGEventSource.keyState(.hidSystemState, key: $0) } ?? false }
        if down != pressed {
            pressed = down
            publish(modifiers.held)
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

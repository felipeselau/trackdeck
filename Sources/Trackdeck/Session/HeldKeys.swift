import AppKit
import TrackdeckCore

extension NSEvent {
    var heldActivationKeys: Set<ActivationKey> {
        let bits: [(UInt, ActivationKey)] = [
            (0x1, .leftControl), (0x2000, .rightControl),
            (0x2, .leftShift), (0x4, .rightShift),
            (0x8, .leftCommand), (0x10, .rightCommand),
            (0x20, .leftOption), (0x40, .rightOption),
            (0x800000, .function),
        ]
        let raw = modifierFlags.rawValue
        return Set(bits.filter { raw & $0.0 != 0 }.map(\.1))
    }
}

@MainActor
final class LocalKeys {
    var onModifiersChanged: ((Set<ActivationKey>) -> Void)?
    var onOrdinaryKey: (() -> Void)?
    var activationKeys: Set<ActivationKey> = []
    private var pressed: Set<ActivationKey> = []
    private var monitor: Any?
    private var resignation: NSObjectProtocol?

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown, .keyUp]) { [weak self] event in
            self?.receive(event) == true ? nil : event
        }
        resignation = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.letGo() }
        }
    }

    private func receive(_ event: NSEvent) -> Bool {
        if event.type == .flagsChanged {
            onModifiersChanged?(event.heldActivationKeys.union(pressed))
            return false
        }
        if let key = ActivationKey.functionRowKey(event.keyCode), activationKeys.contains(key) {
            if event.type == .keyDown { pressed.insert(key) } else { pressed.remove(key) }
            onModifiersChanged?(event.heldActivationKeys.union(pressed))
            return true
        }
        if event.type == .keyDown { onOrdinaryKey?() }
        return false
    }

    private func letGo() {
        pressed = []
        onModifiersChanged?([])
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let resignation { NotificationCenter.default.removeObserver(resignation) }
        monitor = nil
        resignation = nil
        pressed = []
    }
}

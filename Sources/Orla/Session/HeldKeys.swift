import AppKit
import OrlaCore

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
    private var monitor: Any?
    private var resignation: NSObjectProtocol?

    func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { [weak self] event in
            if event.type == .flagsChanged {
                self?.onModifiersChanged?(event.heldActivationKeys)
            } else {
                self?.onOrdinaryKey?()
            }
            return event
        }
        resignation = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.onModifiersChanged?([]) }
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let resignation { NotificationCenter.default.removeObserver(resignation) }
        monitor = nil
        resignation = nil
    }
}

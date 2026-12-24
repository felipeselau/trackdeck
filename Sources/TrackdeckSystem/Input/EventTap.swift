import CoreGraphics
import Foundation

@MainActor
final class EventTap {
    private let handler: (CGEventType, CGEvent) -> Bool
    private let onInterrupted: () -> Void
    private var port: CFMachPort?
    private var source: CFRunLoopSource?

    var isEnabled = false {
        didSet {
            guard oldValue != isEnabled, let port else { return }
            CGEvent.tapEnable(tap: port, enable: isEnabled)
        }
    }

    init?(
        _ types: [CGEventType], at location: CGEventTapLocation,
        onInterrupted: @escaping () -> Void, handler: @escaping (CGEventType, CGEvent) -> Bool
    ) {
        self.handler = handler
        self.onInterrupted = onInterrupted
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        let callback: CGEventTapCallBack = { _, type, event, context in
            guard let context else { return Unmanaged.passUnretained(event) }
            let isSwallowed = MainActor.assumeIsolated {
                Unmanaged<EventTap>.fromOpaque(context).takeUnretainedValue().receive(type, event)
            }
            return isSwallowed ? nil : Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(
            tap: location, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: mask,
            callback: callback, userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return nil }
        CGEvent.tapEnable(tap: port, enable: false)
        self.port = port
        source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    func invalidate() {
        guard let port else { return }
        CGEvent.tapEnable(tap: port, enable: false)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        CFMachPortInvalidate(port)
        self.port = nil
        source = nil
    }

    private func receive(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if isEnabled, let port {
                onInterrupted()
                if isEnabled { CGEvent.tapEnable(tap: port, enable: true) }
            }
            return false
        }
        guard event.getIntegerValueField(.eventSourceUserData) != EventMark.trackdeck else { return false }
        return handler(type, event)
    }
}

enum EventMark {
    static let trackdeck: Int64 = 0x5452_444B
}

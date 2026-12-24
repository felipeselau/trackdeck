import AppKit

@MainActor
final class EventPoster {
    private struct Delivery: @unchecked Sendable {
        var event: CGEvent?
        var location = CGEventTapLocation.cgSessionEventTap
        var pause = 0
    }

    private let queue = DispatchQueue(label: "trackdeck.event-poster", qos: .userInteractive)
    private let source: CGEventSource?

    init() {
        source = CGEventSource(stateID: .privateState)
        source?.userData = EventMark.trackdeck
        source?.localEventsSuppressionInterval = 0
    }

    func post(_ events: [InputEvent]) {
        let deliveries = events.flatMap(deliveries(for:))
        queue.async {
            for delivery in deliveries {
                delivery.event?.post(tap: delivery.location)
                if delivery.pause > 0 { usleep(UInt32(delivery.pause) * 1000) }
            }
        }
    }

    func build(_ event: InputEvent) -> [CGEvent] {
        deliveries(for: event).compactMap(\.event)
    }

    private func deliveries(for event: InputEvent) -> [Delivery] {
        switch event {
        case .key(let stroke):
            [true, false].map { isDown in
                let key = CGEvent(keyboardEventSource: source, virtualKey: stroke.keyCode, keyDown: isDown)
                key?.flags = stroke.flags
                return Delivery(event: mark(key))
            }
        case .text(let text):
            [true, false].map { isDown in
                let key = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: isDown)
                let units = Array(text.utf16)
                key?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: units)
                key?.flags = []
                return Delivery(event: mark(key))
            }
        case .scroll(let pixels):
            [Delivery(event: scroll(pixels))]
        case .media(let key):
            [0xA, 0xB].map { state in
                Delivery(event: mark(media(key, state: state)), location: .cghidEventTap)
            }
        case .pause(let milliseconds):
            [Delivery(pause: milliseconds)]
        }
    }

    private func scroll(_ pixels: Int32) -> CGEvent? {
        let event = CGEvent(
            scrollWheelEvent2Source: source, units: .pixel, wheelCount: 1, wheel1: pixels, wheel2: 0, wheel3: 0
        )
        event?.flags = []
        return mark(event)
    }

    private func media(_ key: Int32, state: Int) -> CGEvent? {
        NSEvent.otherEvent(
            with: .systemDefined, location: .zero, modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(state) << 8),
            timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0, context: nil,
            subtype: 8, data1: Int(key) << 16 | state << 8, data2: -1
        )?.cgEvent
    }

    private func mark(_ event: CGEvent?) -> CGEvent? {
        event?.setIntegerValueField(.eventSourceUserData, value: EventMark.trackdeck)
        return event
    }
}

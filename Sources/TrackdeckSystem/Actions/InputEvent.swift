import CoreGraphics
import TrackdeckCore

struct KeyStroke: Equatable, Sendable {
    var keyCode: UInt16
    var flags: CGEventFlags

    init(_ keyCode: UInt16, _ flags: CGEventFlags = []) {
        self.keyCode = keyCode
        self.flags = flags.union(Self.inherentFlags(of: keyCode))
    }

    init(_ combo: KeyCombo) {
        self.init(combo.keyCode, CGEventFlags(combo.modifiers))
    }

    private static let arrows: Set<UInt16> = [123, 124, 125, 126]
    private static let functionRow: Set<UInt16> = [
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90,
        114, 115, 116, 117, 119, 121,
    ]
    private static let keypad: Set<UInt16> = [65, 67, 69, 75, 76, 78, 81, 82, 83, 84, 85, 86, 87, 88, 89, 91, 92]

    private static func inherentFlags(of keyCode: UInt16) -> CGEventFlags {
        if arrows.contains(keyCode) { return [.maskSecondaryFn, .maskNumericPad] }
        if functionRow.contains(keyCode) { return .maskSecondaryFn }
        if keypad.contains(keyCode) { return .maskNumericPad }
        return []
    }
}

enum InputEvent: Equatable, Sendable {
    case key(KeyStroke)
    case media(Int32)
    case text(String)
    case scroll(Int32)
    case pause(milliseconds: Int)
}

extension CGEventFlags {
    init(_ modifiers: KeyModifiers) {
        self = []
        if modifiers.contains(.command) { insert(.maskCommand) }
        if modifiers.contains(.option) { insert(.maskAlternate) }
        if modifiers.contains(.control) { insert(.maskControl) }
        if modifiers.contains(.shift) { insert(.maskShift) }
        if modifiers.contains(.function) { insert(.maskSecondaryFn) }
    }
}

enum TextChunker {
    static let limit = 20

    static func events(for text: String) -> [InputEvent] {
        var events: [InputEvent] = []
        var chunk = ""
        func flush() {
            guard !chunk.isEmpty else { return }
            events.append(.text(chunk))
            events.append(.pause(milliseconds: 4))
            chunk = ""
        }
        for character in text {
            switch character {
            case "\n", "\r", "\r\n":
                flush()
                events.append(.key(KeyStroke(36)))
                events.append(.pause(milliseconds: 4))
            case "\t":
                flush()
                events.append(.key(KeyStroke(48)))
                events.append(.pause(milliseconds: 4))
            default:
                if chunk.utf16.count + character.utf16.count > limit { flush() }
                chunk.append(character)
            }
        }
        flush()
        return events
    }
}

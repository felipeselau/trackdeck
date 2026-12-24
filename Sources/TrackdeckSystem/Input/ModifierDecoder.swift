import CoreGraphics
import TrackdeckCore

struct ModifierDecoder {
    private struct Side {
        let key: ActivationKey
        let keyCode: UInt16
        let deviceBit: UInt64
        let group: CGEventFlags
    }

    private static let sides = [
        Side(key: .leftControl, keyCode: 59, deviceBit: 0x1, group: .maskControl),
        Side(key: .rightControl, keyCode: 62, deviceBit: 0x2000, group: .maskControl),
        Side(key: .leftShift, keyCode: 56, deviceBit: 0x2, group: .maskShift),
        Side(key: .rightShift, keyCode: 60, deviceBit: 0x4, group: .maskShift),
        Side(key: .leftCommand, keyCode: 55, deviceBit: 0x8, group: .maskCommand),
        Side(key: .rightCommand, keyCode: 54, deviceBit: 0x10, group: .maskCommand),
        Side(key: .leftOption, keyCode: 58, deviceBit: 0x20, group: .maskAlternate),
        Side(key: .rightOption, keyCode: 61, deviceBit: 0x40, group: .maskAlternate),
    ]
    private static let functionKeyCode: UInt16 = 63

    private(set) var held: Set<ActivationKey> = []

    mutating func update(flags: CGEventFlags, keyCode: UInt16) -> Set<ActivationKey>? {
        let previous = held
        for group in [CGEventFlags.maskControl, .maskShift, .maskCommand, .maskAlternate] {
            let members = Self.sides.filter { $0.group == group }
            let marked = members.filter { flags.rawValue & $0.deviceBit != 0 }
            if !flags.contains(group) {
                members.forEach { held.remove($0.key) }
            } else if !marked.isEmpty {
                members.forEach { held.remove($0.key) }
                marked.forEach { held.insert($0.key) }
            } else if let changed = members.first(where: { $0.keyCode == keyCode }) {
                let isLastOne = previous.isDisjoint(with: members.map(\.key).filter { $0 != changed.key })
                if previous.contains(changed.key), !isLastOne {
                    held.remove(changed.key)
                } else {
                    held.insert(changed.key)
                }
            }
        }
        if !flags.contains(.maskSecondaryFn) {
            held.remove(.function)
        } else if keyCode == Self.functionKeyCode {
            held.insert(.function)
        }
        return held == previous ? nil : held
    }

    mutating func dropReleased(flags: CGEventFlags, isDown: (UInt16) -> Bool) -> Set<ActivationKey>? {
        let previous = held
        for side in Self.sides where held.contains(side.key) {
            if !flags.contains(side.group) || !isDown(side.keyCode) { held.remove(side.key) }
        }
        if !flags.contains(.maskSecondaryFn) { held.remove(.function) }
        return held == previous ? nil : held
    }

    static func removing(_ keys: Set<ActivationKey>, from flags: CGEventFlags) -> CGEventFlags {
        var raw = flags.rawValue
        for side in sides {
            let either: ActivationKey = switch side.group {
            case .maskControl: .anyControl
            case .maskShift: .anyShift
            case .maskCommand: .anyCommand
            default: .anyOption
            }
            if keys.contains(side.key) || keys.contains(either) { raw &= ~side.deviceBit }
        }
        for group in [CGEventFlags.maskControl, .maskShift, .maskCommand, .maskAlternate] where flags.contains(group) {
            let bits = sides.filter { $0.group == group }.reduce(UInt64(0)) { $0 | $1.deviceBit }
            if raw & bits == 0, flags.rawValue & bits != 0 { raw &= ~group.rawValue }
        }
        if keys.contains(.function) { raw &= ~CGEventFlags.maskSecondaryFn.rawValue }
        return CGEventFlags(rawValue: raw)
    }

    mutating func reset() -> Set<ActivationKey>? {
        defer { held = [] }
        return held.isEmpty ? nil : []
    }
}

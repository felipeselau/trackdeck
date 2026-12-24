import Foundation
import TrackdeckCore

struct Contact: Equatable, Sendable {
    var identifier: Int
    var position: PadPoint
    var isLanding = false
}

enum ContactDecoder {
    static let stride = 96
    static let maximumContacts = 32

    private static let identifierOffset = 16
    private static let stateOffset = 20
    private static let positionXOffset = 32
    private static let positionYOffset = 36
    private static let makeTouch: Int32 = 3
    private static let touching: Int32 = 4
    private static let tolerance: Float = 0.1

    static func decode(_ base: UnsafeRawPointer?, count: Int) -> [Contact]? {
        guard count > 0 else { return count == 0 ? [] : nil }
        guard let base, count <= maximumContacts else { return nil }
        var contacts: [Contact] = []
        for index in 0..<count {
            let record = base + index * stride
            let state = record.loadUnaligned(fromByteOffset: stateOffset, as: Int32.self)
            guard state == makeTouch || state == touching else { continue }
            let identifier = record.loadUnaligned(fromByteOffset: identifierOffset, as: Int32.self)
            let x = record.loadUnaligned(fromByteOffset: positionXOffset, as: Float.self)
            let y = record.loadUnaligned(fromByteOffset: positionYOffset, as: Float.self)
            guard (0..<Int32(TouchID.span)).contains(identifier), let x = unit(x), let y = unit(y) else { return nil }
            guard !contacts.contains(where: { $0.identifier == Int(identifier) }) else { return nil }
            contacts.append(Contact(identifier: Int(identifier), position: PadPoint(x: x, y: y), isLanding: state == makeTouch))
        }
        return contacts
    }

    private static func unit(_ value: Float) -> Double? {
        guard value.isFinite, value >= -tolerance, value <= 1 + tolerance else { return nil }
        return Double(min(max(value, 0), 1))
    }
}

enum TouchID {
    static let span = 65_536
    static func make(device: Int, contact: Int) -> Int { device * span + contact }
}

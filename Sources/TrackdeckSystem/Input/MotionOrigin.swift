import Foundation

struct MotionOrigin {
    static let touchSubtype: Int64 = 3
    static let settling: TimeInterval = 0.15

    var watchingSince: TimeInterval
    var isButtonHeld: Bool

    func isMouse(subtype: Int64, lastTouch: TimeInterval, now: TimeInterval) -> Bool {
        if subtype == Self.touchSubtype { return false }
        if isButtonHeld { return true }
        return now - lastTouch > Self.settling && now - watchingSince > Self.settling
    }
}

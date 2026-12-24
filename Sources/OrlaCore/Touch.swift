import Foundation

public struct Touch: Hashable, Sendable {
    public var id: Int
    public var position: PadPoint
    public init(id: Int, position: PadPoint) { self.id = id; self.position = position }
}

public struct TouchFrame: Hashable, Sendable {
    public var time: TimeInterval
    public var touches: [Touch]
    public init(time: TimeInterval, touches: [Touch]) { self.time = time; self.touches = touches }
}

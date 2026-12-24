import Foundation

public enum PadEvent: Equatable, Sendable {
    case sliderBegan(PadEdge, position: Double)
    case sliderMoved(PadEdge, position: Double)
    case sliderStepped(PadEdge, steps: Int)
    case buttonHovered(Int)
    case buttonFired(Int)
    case strokeBegan
    case strokeMoved([PadPoint])
    case strokeEnded(Stroke)
    case ended
}

public struct GestureEngine: Sendable {
    public init(layout: PadLayout, surface: PadSurface, sensitivity: Double) {}
    public mutating func handle(_ frame: TouchFrame) -> [PadEvent] { [] }
    public mutating func cancel() -> [PadEvent] { [] }
    public var ownsPointer: Bool { false }
    public func shouldSwallowClick(at time: TimeInterval) -> Bool { false }
}

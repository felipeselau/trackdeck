import Foundation

public struct PadPoint: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
}

public struct PadSurface: Codable, Hashable, Sendable {
    public var width: Double
    public var height: Double
    public init(width: Double, height: Double) { self.width = width; self.height = height }
    public static let builtIn = PadSurface(width: 130, height: 80)
}

public enum PadEdge: String, Codable, Hashable, Sendable, CaseIterable {
    case left, right, bottom
}

public enum PadZone: Hashable, Sendable {
    case slider(PadEdge)
    case button(Int)
    case canvas
}

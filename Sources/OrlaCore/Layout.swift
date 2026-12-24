import Foundation

public struct PadButton: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var action: PadAction
    public var weight: Double
    public init(id: UUID = UUID(), action: PadAction, weight: Double = 1) {
        self.id = id; self.action = action; self.weight = weight
    }
}

public struct Stroke: Codable, Hashable, Sendable {
    public var points: [PadPoint]
    public init(points: [PadPoint]) { self.points = points }
}

public struct ShapeBinding: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var name: String
    public var samples: [Stroke]
    public var action: PadAction
    public init(id: UUID = UUID(), name: String, samples: [Stroke], action: PadAction) {
        self.id = id; self.name = name; self.samples = samples; self.action = action
    }
}

public struct PadLayout: Codable, Hashable, Sendable, Identifiable {
    public static let maximumButtons = 8

    public var id: UUID
    public var name: String
    public var bundleID: String?
    public var left: SliderFunction?
    public var right: SliderFunction?
    public var bottom: SliderFunction?
    public var buttons: [PadButton]
    public var isCanvasEnabled: Bool
    public var shapes: [ShapeBinding]

    public init(
        id: UUID = UUID(), name: String, bundleID: String? = nil,
        left: SliderFunction? = nil, right: SliderFunction? = nil, bottom: SliderFunction? = nil,
        buttons: [PadButton] = [], isCanvasEnabled: Bool = true, shapes: [ShapeBinding] = []
    ) {
        self.id = id; self.name = name; self.bundleID = bundleID
        self.left = left; self.right = right; self.bottom = bottom
        self.buttons = buttons; self.isCanvasEnabled = isCanvasEnabled; self.shapes = shapes
    }

    public func slider(on edge: PadEdge) -> SliderFunction? {
        switch edge {
        case .left: left
        case .right: right
        case .bottom: bottom
        }
    }
}

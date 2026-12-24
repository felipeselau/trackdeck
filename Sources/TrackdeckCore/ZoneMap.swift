import CoreGraphics
import Foundation

public struct ZoneMap: Sendable {
    public static let sliderWidth = 0.12
    public static let bottomHeight = 0.16
    public static let buttonHeight = 0.24

    private static let buttonsThatHonourWeight = 3
    private static let weightRange = 0.25...4.0

    private let edges: Set<PadEdge>
    private let buttons: [CGRect]
    private let isCanvasEnabled: Bool

    public init(layout: PadLayout) {
        edges = Set(PadEdge.allCases.filter { layout.slider(on: $0) != nil })
        buttons = Self.frames(for: Array(layout.buttons.prefix(PadLayout.maximumButtons)))
        isCanvasEnabled = layout.isCanvasEnabled
    }

    public func zone(at point: PadPoint) -> PadZone? {
        guard point.x.isFinite, point.y.isFinite else { return nil }
        if point.x < Self.sliderWidth { return edges.contains(.left) ? .slider(.left) : nil }
        if point.x > 1 - Self.sliderWidth { return edges.contains(.right) ? .slider(.right) : nil }
        if point.y < Self.bottomHeight { return edges.contains(.bottom) ? .slider(.bottom) : nil }
        if point.y > 1 - Self.buttonHeight {
            guard !buttons.isEmpty else { return nil }
            let index = buttons.firstIndex { point.x < $0.maxX } ?? buttons.count - 1
            return .button(index)
        }
        return isCanvasEnabled ? .canvas : nil
    }

    public func sliderFrame(_ edge: PadEdge) -> CGRect? {
        guard edges.contains(edge) else { return nil }
        switch edge {
        case .left:
            return CGRect(x: 0, y: 0, width: Self.sliderWidth, height: 1)
        case .right:
            return CGRect(x: 1 - Self.sliderWidth, y: 0, width: Self.sliderWidth, height: 1)
        case .bottom:
            return CGRect(x: Self.sliderWidth, y: 0, width: 1 - 2 * Self.sliderWidth, height: Self.bottomHeight)
        }
    }

    public func buttonFrames() -> [CGRect] { buttons }

    public func canvasFrame() -> CGRect {
        CGRect(
            x: Self.sliderWidth, y: Self.bottomHeight,
            width: 1 - 2 * Self.sliderWidth, height: 1 - Self.bottomHeight - Self.buttonHeight
        )
    }

    private static func frames(for buttons: [PadButton]) -> [CGRect] {
        let weights = buttons.map { button -> Double in
            guard buttons.count <= buttonsThatHonourWeight, button.weight.isFinite else { return 1 }
            return min(max(button.weight, weightRange.lowerBound), weightRange.upperBound)
        }
        let total = weights.reduce(0, +)
        let row = 1 - 2 * sliderWidth
        var x = sliderWidth
        return weights.map { weight in
            let width = row * weight / total
            defer { x += width }
            return CGRect(x: x, y: 1 - buttonHeight, width: width, height: buttonHeight)
        }
    }
}

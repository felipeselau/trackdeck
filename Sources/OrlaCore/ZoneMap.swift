import Foundation

public struct ZoneMap: Sendable {
    public static let sliderWidth = 0.12
    public static let bottomHeight = 0.16
    public static let buttonHeight = 0.24

    private let layout: PadLayout

    public init(layout: PadLayout) { self.layout = layout }

    public func zone(at point: PadPoint) -> PadZone? { nil }
    public func sliderFrame(_ edge: PadEdge) -> CGRect? { nil }
    public func buttonFrames() -> [CGRect] { [] }
    public func canvasFrame() -> CGRect { .zero }
}

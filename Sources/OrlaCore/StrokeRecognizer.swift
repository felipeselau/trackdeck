import Foundation

public enum RecognitionResult: Equatable, Sendable {
    case match(UUID, confidence: Double)
    case ambiguous
    case none
}

public struct StrokeRecognizer: Sendable {
    public init(shapes: [ShapeBinding], surface: PadSurface) {}
    public func recognize(_ stroke: Stroke) -> RecognitionResult { .none }
    public static func conflict(for samples: [Stroke], among shapes: [ShapeBinding], surface: PadSurface) -> ShapeBinding? { nil }
    public static func isUsable(_ stroke: Stroke, surface: PadSurface) -> Bool { false }
}

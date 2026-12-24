import Foundation

public struct DragEngine: Sendable {
    public static let threshold = 40.0
    public static let slack = 4.0
    static let dominance = 1.5
    static let pause: TimeInterval = 0.25

    public private(set) var hasFired = false
    public private(set) var reach = 0.0
    private let threshold: Double
    private var isArmed = true
    private var x = 0.0
    private var y = 0.0
    private var lastMove: TimeInterval?

    public init(sensitivity: Double = 1) {
        let scale = sensitivity.isFinite && sensitivity > 0 ? min(max(sensitivity, 0.25), 4) : 1
        threshold = Self.threshold / scale
    }

    public var isDeliberate: Bool { reach > Self.slack }

    public var heading: DragDirection? {
        guard isArmed, max(abs(x), abs(y)) > Self.slack else { return nil }
        return direction
    }

    public mutating func move(right dx: Double, down dy: Double, at time: TimeInterval) -> DragDirection? {
        if let lastMove, time - lastMove > Self.pause {
            x = 0
            y = 0
            isArmed = true
        }
        lastMove = time
        guard isArmed, dx.isFinite, dy.isFinite else { return nil }
        x += dx
        y += dy
        reach = max(reach, abs(x), abs(y))
        guard max(abs(x), abs(y)) >= threshold, let direction else { return nil }
        isArmed = false
        hasFired = true
        return direction
    }

    private var direction: DragDirection? {
        if abs(x) >= abs(y) * Self.dominance { return x > 0 ? .right : .left }
        if abs(y) >= abs(x) * Self.dominance { return y > 0 ? .down : .up }
        return nil
    }
}

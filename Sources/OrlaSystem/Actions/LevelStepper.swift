import Foundation

struct LevelStepper {
    static let memory: TimeInterval = 1

    private var target: Double?
    private var changed: TimeInterval = 0

    mutating func next(from current: Double, steps: Int, size: Double, now: TimeInterval) -> Double {
        var base = current
        if let target, now - changed < Self.memory, abs(target - current) <= 0.08 { base = target }
        let next = min(max(base + Double(steps) * size, 0), 1)
        target = next
        changed = now
        return next
    }
}

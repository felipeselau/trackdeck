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

@MainActor
struct LevelChanger {
    private var steppers: [Level: LevelStepper] = [:]

    mutating func change(_ level: Level, on control: any LevelControl, steps: Int, size: Double, now: TimeInterval) {
        guard let current = control.stored() else { return }
        control.write(steppers[level, default: LevelStepper()].next(from: current, steps: steps, size: size, now: now))
    }
}

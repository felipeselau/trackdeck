import Foundation

public struct ActivationTracker: Sendable {
    public enum Change: Equatable, Sendable { case activated, deactivated }

    private let keys: Set<ActivationKey>
    private var isAnyKeyHeld = false
    private var isActive = false
    private var isStoodDown = false

    public init(keys: Set<ActivationKey>) { self.keys = keys }

    public mutating func modifiersChanged(_ held: Set<ActivationKey>) -> Change? {
        isAnyKeyHeld = keys.contains { !$0.sides.isDisjoint(with: held) }
        if !isAnyKeyHeld { isStoodDown = false }
        let isComplete = !keys.isEmpty && keys.allSatisfy { !$0.sides.isDisjoint(with: held) }
        return setActive(isComplete && !isStoodDown)
    }

    public mutating func ordinaryKeyPressed() -> Change? {
        if isAnyKeyHeld { isStoodDown = true }
        return setActive(false)
    }

    private mutating func setActive(_ active: Bool) -> Change? {
        guard active != isActive else { return nil }
        isActive = active
        return active ? .activated : .deactivated
    }
}

private extension ActivationKey {
    var sides: Set<ActivationKey> {
        switch self {
        case .anyCommand: [.leftCommand, .rightCommand]
        case .anyOption: [.leftOption, .rightOption]
        case .anyControl: [.leftControl, .rightControl]
        case .anyShift: [.leftShift, .rightShift]
        default: [self]
        }
    }
}

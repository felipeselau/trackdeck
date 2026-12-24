import Foundation

public struct ActivationTracker: Sendable {
    public enum Change: Equatable, Sendable { case activated, deactivated }

    public init(keys: Set<ActivationKey>) {}
    public mutating func modifiersChanged(_ held: Set<ActivationKey>) -> Change? { nil }
    public mutating func ordinaryKeyPressed() -> Change? { nil }
}

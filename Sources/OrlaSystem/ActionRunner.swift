import Foundation
import OrlaCore

@MainActor
public final class ActionRunner {
    public init() {}
    public func run(_ action: PadAction) {}
    public func step(_ function: SliderFunction, by steps: Int) {}
    public func level(of function: SliderFunction) -> Double? { nil }
}

import Foundation
import OrlaCore

@MainActor
public final class InputMonitor {
    public init() {}
    public var onModifiersChanged: ((Set<ActivationKey>) -> Void)?
    public var onOrdinaryKey: (() -> Void)?
    public var shouldSwallowClick: (() -> Bool)?
    public var isPointerHeld = false
    public func start() -> Bool { false }
    public func stop() {}
}

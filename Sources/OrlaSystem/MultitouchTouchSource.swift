import Foundation
import OrlaCore

@MainActor
public final class MultitouchTouchSource: TouchSource {
    public var onFrame: ((TouchFrame, PadSurface) -> Void)?
    public init() {}
    public func start() throws {}
    public func stop() {}
}

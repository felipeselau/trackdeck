import Foundation
import OrlaCore

@MainActor
public protocol TouchSource: AnyObject {
    var onFrame: ((TouchFrame, PadSurface) -> Void)? { get set }
    func start() throws
    func stop()
}

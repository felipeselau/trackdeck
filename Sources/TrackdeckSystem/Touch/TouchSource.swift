import Foundation
import TrackdeckCore

@MainActor
public protocol TouchSource: AnyObject {
    var onFrame: ((TouchFrame, PadSurface) -> Void)? { get set }
    var onInterrupted: (() -> Void)? { get set }
    func start() throws
    func stop()
}

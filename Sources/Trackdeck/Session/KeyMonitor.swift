import TrackdeckCore
import TrackdeckSystem

@MainActor
protocol KeyMonitor: AnyObject {
    var onModifiersChanged: ((Set<ActivationKey>) -> Void)? { get set }
    var onOrdinaryKey: (() -> Void)? { get set }
    var shouldSwallowClick: (() -> Bool)? { get set }
    var isPadOpen: (() -> Bool)? { get set }
    var activationKeys: Set<ActivationKey> { get set }
    var gestureButtons: Set<Int> { get set }
    var onGestureButton: ((GestureButtonPhase) -> Bool)? { get set }
    var onMouseMotion: ((Double, Double) -> Bool)? { get set }
    var watchesMotion: Bool { get set }
    var isPointerHeld: Bool { get set }
    func start() -> Bool
    func stop()
    func click(_ button: Int)
}

@MainActor
protocol FrontAppSource: AnyObject {
    var bundleID: String? { get }
    var onChange: ((String?) -> Void)? { get set }
}

extension InputMonitor: KeyMonitor {}
extension FrontmostApp: FrontAppSource {}

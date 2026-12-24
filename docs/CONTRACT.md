# Interfaces between modules

Types already in `Sources/TrackdeckCore/{Geometry,Touch,Actions,Layout,Configuration}.swift` are fixed.
Do not change them without saying so in your report. The interfaces below are what each owner must
deliver, with these exact names and signatures, so that all targets compile together.

Coordinates: `PadPoint` is normalised 0...1 with the origin at the BOTTOM LEFT, as the hardware reports.
`PadSurface` is the physical size in millimetres; use it for every distance or shape comparison.

## TrackdeckCore, owner: core

```swift
public struct ZoneMap: Sendable {            // the one source of truth for zone geometry; UI draws from it
    public init(layout: PadLayout)
    public static let sliderWidth: Double    // fraction of pad width, left and right
    public static let bottomHeight: Double
    public static let buttonHeight: Double
    public func zone(at point: PadPoint) -> PadZone?          // nil where that part is turned off
    public func sliderFrame(_ edge: PadEdge) -> CGRect?       // normalised, bottom-left origin
    public func buttonFrames() -> [CGRect]                    // honours weight only with 3 or fewer buttons
    public func canvasFrame() -> CGRect
}

public enum PadEvent: Equatable, Sendable {
    case sliderBegan(PadEdge, position: Double)               // position 0...1 along the edge
    case sliderMoved(PadEdge, position: Double)
    case sliderStepped(PadEdge, steps: Int)                   // + is up or right
    case buttonHovered(Int)
    case buttonFired(Int)                                     // on lift inside the button
    case strokeBegan
    case strokeMoved([PadPoint])
    case strokeEnded(Stroke)
    case ended                                                // finger lifted, or gesture cancelled
}

public struct GestureEngine: Sendable {
    public init(layout: PadLayout, surface: PadSurface, sensitivity: Double)
    public mutating func handle(_ frame: TouchFrame) -> [PadEvent]
    public mutating func cancel() -> [PadEvent]
    public var ownsPointer: Bool { get }                      // pad owns the current touch: hold pointer, swallow clicks
    public func shouldSwallowClick(at time: TimeInterval) -> Bool   // also true just after an owned touch lifts (tap-to-click arrives late)
}
```
Rules: the zone where a finger lands owns it until lift. Two or more fingers cancel and nothing resumes
until all fingers lift. A finger already down when the pad activates is ignored until it lifts. A touch
in the canvas without real movement is an ordinary click, so it is not swallowed. A nil slider, an empty
button row or a disabled canvas gives that part back to macOS.

```swift
public enum RecognitionResult: Equatable, Sendable { case match(UUID, confidence: Double), ambiguous, none }
public struct StrokeRecognizer: Sendable {
    public init(shapes: [ShapeBinding], surface: PadSurface)
    public func recognize(_ stroke: Stroke) -> RecognitionResult
    public static func conflict(for samples: [Stroke], among shapes: [ShapeBinding], surface: PadSurface) -> ShapeBinding?
    public static func isUsable(_ stroke: Stroke, surface: PadSurface) -> Bool
}

public struct ActivationTracker: Sendable {                   // pure logic, no CGEvent
    public init(keys: Set<ActivationKey>)
    public enum Change: Equatable, Sendable { case activated, deactivated }
    public mutating func modifiersChanged(_ held: Set<ActivationKey>) -> Change?  // held = concrete left/right/function keys, never any*
    public mutating func ordinaryKeyPressed() -> Change?      // a real shortcut: stand down until every activation key is released
}

public enum DragDirection { case up, down, left, right }
public struct MouseGestures: Codable, Hashable, Sendable {    // one set for every app, kept in Configuration.mouse
    public var isEnabled: Bool; public var usesActivationKey: Bool
    public var buttons: Set<Int>                              // CGEvent button numbers, 2 or higher; 2 is the wheel
    public var click: PadAction?                              // nil keeps the ordinary click of the button
    public subscript(direction: DragDirection) -> PadAction { get set }
    public var excludedApps: Set<String>                      // bundle IDs where the mouse is left alone, buttons and key
    public var sensitivity: Double                            // 1 is a 40-point drag, 2 is half of it
    public func works(inApp bundleID: String?) -> Bool
    public static let anyMouse: MouseGestures                 // the default
    public static let masterPreset: MouseGestures
    public func adopting(_ preset: MouseGestures) -> MouseGestures
}
public struct DragEngine: Sendable {                          // pure logic; fires once per drag, again after a pause
    public init(sensitivity: Double = 1)
    public mutating func move(right: Double, down: Double, at: TimeInterval) -> DragDirection?
    public var heading: DragDirection? { get }
    public var hasFired: Bool { get }
    public var isDeliberate: Bool { get }
}

public extension SystemAction { var category: ActionCategory { get } }
public extension SliderFunction { static var builtIns: [SliderFunction] { get }; var detents: Int { get } }

public struct PadTemplate: Identifiable, Sendable {
    public enum Kind: String, Sendable { case general, app }
    public var id: String; public var name: String; public var kind: Kind
    public var bundleIDs: [String]                            // empty for general
    public var layout: PadLayout                              // canonical content
    public func instantiate(bundleID: String?) -> PadLayout   // fresh ids
    public static let all: [PadTemplate]
}
public extension Configuration { static var starter: Configuration { get } }

public final class ConfigurationStore {
    public init(directory: URL)
    public func load() -> LoadResult                          // starter when missing; an unreadable file is kept aside, never overwritten
    public struct LoadResult { public var configuration: Configuration; public var recoveredFrom: URL? }
    public func save(_ configuration: Configuration) throws   // atomic
    public static func exportLayout(_ layout: PadLayout) throws -> Data
    public static func importLayout(_ data: Data) throws -> PadLayout   // validates: size, counts, versions, finite numbers
}
public enum SettingsMigration {
    public static func adoptFormerSettings(in support: URL, as folder: String)   // once: copies the settings kept under the former name
}
public extension PadLayout { var sensitiveActions: [PadAction] { get } }  // keystroke, text, file, link, shortcut: shown before an import is accepted
```

## TrackdeckSystem, owner: system

```swift
@MainActor public protocol TouchSource: AnyObject {
    var onFrame: ((TouchFrame, PadSurface) -> Void)? { get set }   // called on the main actor
    var onInterrupted: (() -> Void)? { get set }               // main actor; sleep or device change cut a touch short: call engine.cancel(), it is not a lift
    func start() throws
    func stop()
}
@MainActor public final class MultitouchTouchSource: TouchSource { public init() }
@MainActor public final class ScriptedTouchSource: TouchSource {    // demo and tests, no hardware
    public init(frames: [TouchFrame], loops: Bool)
}

@MainActor public final class InputMonitor {                  // the event tap; needs Accessibility
    public init()
    public var onModifiersChanged: ((Set<ActivationKey>) -> Void)?
    public var onOrdinaryKey: (() -> Void)?
    public var shouldSwallowClick: (() -> Bool)?
    public var activationKeys: Set<ActivationKey>             // F13 to F20 are swallowed only while listed here
    public var isPadOpen: (() -> Bool)?                       // clicks that pass while open lose the activation modifiers
    public var gestureButtons: Set<Int>                       // swallowed only when onGestureButton accepts the press
    public var onGestureButton: ((GestureButtonPhase) -> Bool)?   // pressed(button), released, cancelled
    public var watchesMotion: Bool                            // the motion tap runs only while this or isPointerHeld is on
    public var onMouseMotion: ((Double, Double) -> Bool)?     // mouse only, never the trackpad; true swallows the movement
    public func click(_ button: Int)                          // gives back the ordinary click of the gesture button
    public var isPointerHeld: Bool { get set }                // always released on stop, on tap failure and on termination
    public func start() -> Bool
    public func stop()
}

@MainActor public final class ActionRunner {
    public init()
    public func run(_ action: PadAction)
    public func step(_ function: SliderFunction, by steps: Int)
    public func level(of function: SliderFunction) -> Double?  // 0...1 for volume, brightness, keyboard brightness
}
@MainActor public final class Haptics { public init(); public func tick() }
@MainActor public enum Accessibility {
    public static var isGranted: Bool { get }
    public static func prompt()
    public static func openSettings()
}
@MainActor public final class FrontmostApp { public init(); public var bundleID: String? { get }; public var onChange: ((String?) -> Void)? }
```

## Trackdeck (app), owner: interface

`PadSession` wires the pieces: activation, touch source, engine, recogniser, runner, haptics and HUD.
All user-visible text lives in this target. Keys are English, translated in `Resources/pt-BR.lproj/Localizable.strings`.

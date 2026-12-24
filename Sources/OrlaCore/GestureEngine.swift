import CoreGraphics
import Foundation

public enum PadEvent: Equatable, Sendable {
    case sliderBegan(PadEdge, position: Double)
    case sliderMoved(PadEdge, position: Double)
    case sliderStepped(PadEdge, steps: Int)
    case buttonHovered(Int)
    case buttonFired(Int)
    case strokeBegan
    case strokeMoved([PadPoint])
    case strokeEnded(Stroke)
    case ended
}

public struct GestureEngine: Sendable {
    private enum Gesture: Sendable {
        case slider(SliderTrack)
        case button(Int)
        case press(StrokeTrace)
        case stroke(StrokeTrace)
        case finished
    }

    private enum State: Sendable {
        case idle
        case waitingForLift
        case tracking(finger: Int, Gesture)
    }

    private static let strokeThreshold = 3.0
    private static let rowMargin = 3.0
    private static let lateClickWindow = -0.1...0.4

    private let layout: PadLayout
    private let zones: ZoneMap
    private let surface: PadSurface
    private let sensitivity: Double
    private var state = State.waitingForLift
    private var lastFrameTime: TimeInterval = 0
    private var ownedUntil: TimeInterval?
    private var ownsClicksUntilLift = false

    public init(layout: PadLayout, surface: PadSurface, sensitivity: Double) {
        self.layout = layout
        self.surface = surface.isUsable ? surface : .builtIn
        self.sensitivity = sensitivity.isFinite && sensitivity > 0 ? min(max(sensitivity, 0.25), 4) : 1
        zones = ZoneMap(layout: layout)
    }

    public var ownsPointer: Bool {
        if case .tracking = state { return true }
        return false
    }

    public func shouldSwallowClick(at time: TimeInterval) -> Bool {
        if ownsClicksUntilLift || isTrackingOwnedTouch { return true }
        if case .tracking = state { return false }
        guard let ownedUntil else { return false }
        return Self.lateClickWindow.contains(time - ownedUntil)
    }

    public mutating func handle(_ frame: TouchFrame) -> [PadEvent] {
        lastFrameTime = frame.time
        guard frame.touches.count < 2 else {
            if isTrackingOwnedTouch { ownsClicksUntilLift = true }
            return cancel(thenWaitForLift: true)
        }
        guard let touch = frame.touches.first else { return lift() }
        guard touch.position.x.isFinite, touch.position.y.isFinite else { return [] }

        switch state {
        case .waitingForLift:
            return []
        case .idle:
            return land(touch)
        case .tracking(let finger, let gesture):
            guard finger == touch.id else { return lift() + land(touch) }
            return move(gesture, finger: finger, to: touch.position)
        }
    }

    public mutating func cancel() -> [PadEvent] {
        if shouldSwallowClick(at: lastFrameTime) { ownedUntil = lastFrameTime }
        ownsClicksUntilLift = false
        return cancel(thenWaitForLift: ownsPointer)
    }

    private mutating func cancel(thenWaitForLift waits: Bool) -> [PadEvent] {
        let events: [PadEvent] = isShowingGesture ? [.ended] : []
        if waits { state = .waitingForLift }
        return events
    }

    private var isTrackingOwnedTouch: Bool {
        guard case .tracking(_, let gesture) = state else { return false }
        if case .press = gesture { return false }
        return true
    }

    private var isShowingGesture: Bool {
        guard case .tracking(_, let gesture) = state else { return false }
        switch gesture {
        case .slider, .button, .stroke: return true
        case .press, .finished: return false
        }
    }

    private mutating func land(_ touch: Touch) -> [PadEvent] {
        guard let zone = zones.zone(at: touch.position) else {
            state = .waitingForLift
            return []
        }
        switch zone {
        case .slider(let edge):
            guard let function = layout.slider(on: edge), let frame = zones.sliderFrame(edge) else { return [] }
            let track = SliderTrack(
                edge: edge, frame: frame, surface: surface,
                detents: function.detents, sensitivity: sensitivity, start: touch.position
            )
            state = .tracking(finger: touch.id, .slider(track))
            return [.sliderBegan(edge, position: track.position)]
        case .button(let index):
            state = .tracking(finger: touch.id, .button(index))
            return [.buttonHovered(index)]
        case .canvas:
            state = .tracking(finger: touch.id, .press(StrokeTrace(start: touch.position, surface: surface)))
            return []
        }
    }

    private mutating func move(_ gesture: Gesture, finger: Int, to point: PadPoint) -> [PadEvent] {
        switch gesture {
        case .slider(var track):
            let previous = track.position
            let steps = track.move(to: point)
            state = .tracking(finger: finger, .slider(track))
            var events: [PadEvent] = []
            if track.position != previous { events.append(.sliderMoved(track.edge, position: track.position)) }
            if steps != 0 { events.append(.sliderStepped(track.edge, steps: steps)) }
            return events

        case .button(let index):
            guard let hovered = button(near: point) else {
                state = .tracking(finger: finger, .finished)
                return [.ended]
            }
            guard hovered != index else { return [] }
            state = .tracking(finger: finger, .button(hovered))
            return [.buttonHovered(hovered)]

        case .press(var trace):
            trace.append(point)
            guard trace.distanceFromStart(to: point) >= Self.strokeThreshold else {
                state = .tracking(finger: finger, .press(trace))
                return []
            }
            state = .tracking(finger: finger, .stroke(trace))
            return [.strokeBegan, .strokeMoved(trace.points)]

        case .stroke(var trace):
            let grew = trace.append(point)
            state = .tracking(finger: finger, .stroke(trace))
            return grew ? [.strokeMoved(trace.points)] : []

        case .finished:
            return []
        }
    }

    private mutating func lift() -> [PadEvent] {
        defer { state = .idle }
        if ownsClicksUntilLift {
            ownsClicksUntilLift = false
            ownedUntil = lastFrameTime
        }
        guard case .tracking(_, let gesture) = state else { return [] }
        switch gesture {
        case .press:
            return []
        case .finished:
            ownedUntil = lastFrameTime
            return []
        case .slider:
            ownedUntil = lastFrameTime
            return [.ended]
        case .button(let index):
            ownedUntil = lastFrameTime
            return [.buttonFired(index), .ended]
        case .stroke(let trace):
            ownedUntil = lastFrameTime
            return [.strokeEnded(Stroke(points: trace.points)), .ended]
        }
    }

    private func button(near point: PadPoint) -> Int? {
        let marginX = Self.rowMargin / surface.width
        let marginY = Self.rowMargin / surface.height
        let row = ZoneMap.sliderWidth...(1 - ZoneMap.sliderWidth)
        let floor = 1 - ZoneMap.buttonHeight
        guard point.y >= floor - marginY,
              point.x >= row.lowerBound - marginX, point.x <= row.upperBound + marginX else { return nil }
        let inside = PadPoint(
            x: min(max(point.x, row.lowerBound), row.upperBound),
            y: max(point.y, floor.nextUp)
        )
        guard case .button(let index) = zones.zone(at: inside) else { return nil }
        return index
    }
}

private struct SliderTrack: Sendable {
    private static let referenceTravel = 80.0
    private static let smallestStep = 1.0
    private static let reversal = 0.6
    private static let rounding = 1e-6

    let edge: PadEdge
    private(set) var position: Double
    private let origin: Double
    private let length: Double
    private let millimetres: Double
    private let step: Double
    private var anchor: Double
    private var direction = 0.0

    init(
        edge: PadEdge, frame: CGRect, surface: PadSurface,
        detents: Int, sensitivity: Double, start: PadPoint
    ) {
        let isHorizontal = edge == .bottom
        self.edge = edge
        origin = isHorizontal ? frame.minX : frame.minY
        length = isHorizontal ? frame.width : frame.height
        millimetres = isHorizontal ? surface.width : surface.height
        step = max(Self.referenceTravel / Double(max(detents, 1)) / sensitivity, Self.smallestStep)
        let along = isHorizontal ? start.x : start.y
        anchor = along * millimetres
        position = min(max((along - origin) / length, 0), 1)
    }

    mutating func move(to point: PadPoint) -> Int {
        let along = edge == .bottom ? point.x : point.y
        position = min(max((along - origin) / length, 0), 1)

        let travel = (min(max(along, 0), 1) * millimetres - anchor) / step
        let heading: Double = travel < 0 ? -1 : 1
        let threshold = heading == -direction ? Self.reversal : 1
        let excess = abs(travel) - threshold + Self.rounding
        guard excess >= 0 else { return 0 }
        let extra = excess.rounded(.down)
        anchor += heading * (threshold + extra) * step
        direction = heading
        return Int(heading * (1 + extra))
    }
}

private struct StrokeTrace: Sendable {
    private static let capacity = 256

    private let surface: PadSurface
    private var kept: [PadPoint]
    private var tip: PadPoint
    private var spacing = 0.5

    init(start: PadPoint, surface: PadSurface) {
        self.surface = surface
        kept = [start]
        tip = start
    }

    var points: [PadPoint] {
        guard kept[kept.count - 1] != tip else { return kept }
        return kept + [tip]
    }

    func distanceFromStart(to point: PadPoint) -> Double { distance(kept[0], point) }

    @discardableResult mutating func append(_ point: PadPoint) -> Bool {
        tip = point
        guard distance(kept[kept.count - 1], point) >= spacing else { return false }
        kept.append(point)
        if kept.count >= Self.capacity {
            kept = kept.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element)
            spacing *= 2
        }
        return true
    }

    private func distance(_ a: PadPoint, _ b: PadPoint) -> Double {
        hypot((a.x - b.x) * surface.width, (a.y - b.y) * surface.height)
    }
}

extension PadSurface {
    var isUsable: Bool { width.isFinite && height.isFinite && width > 1 && height > 1 }
}

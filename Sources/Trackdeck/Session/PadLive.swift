import Observation
import TrackdeckCore

enum PadOutcome: Equatable {
    case fired(Int)
    case matched(ShapeBinding)
    case dragged(DragDirection)
    case unrecognised
    case ambiguous
}

@MainActor
@Observable
final class PadLive {
    var layout: PadLayout
    var surface = PadSurface.builtIn
    var isActive = false
    var zone: PadZone?
    var position = 0.0
    var level: Double?
    var levels: [PadEdge: Double] = [:]
    var travel = 0
    var stroke: [PadPoint] = []
    var outcome: PadOutcome?
    var source = PointerSource.trackpad
    var mouse = MouseGestures()
    var heading: DragDirection?

    var firedButton: Int? {
        if case .fired(let index) = outcome { index } else { nil }
    }

    init(layout: PadLayout) { self.layout = layout }

    func clean() {
        zone = nil
        level = nil
        travel = 0
        stroke = []
        outcome = nil
        heading = nil
    }
}

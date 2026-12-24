import TrackdeckCore
import SwiftUI

struct PadCaption {
    var symbol: String
    var title: String
    var value: String?
    var isProblem = false
}

@MainActor
extension PadLive {
    var caption: PadCaption {
        switch outcome {
        case .fired(let index): return button(index)
        case .matched(let shape):
            return PadCaption(symbol: shape.action.symbol, title: shape.action.title, value: shape.name)
        case .unrecognised: return PadCaption(symbol: "questionmark", title: L("No shape matched"), isProblem: true)
        case .ambiguous: return PadCaption(symbol: "questionmark", title: L("Too close to two shapes"), isProblem: true)
        case nil: break
        }
        switch zone {
        case .slider(let edge):
            guard let function = layout.slider(on: edge) else { break }
            return PadCaption(symbol: function.symbol, title: function.title, value: reading)
        case .button(let index): return button(index)
        case .canvas where !stroke.isEmpty:
            return PadCaption(symbol: "scribble", title: L("Drawing"))
        default: break
        }
        return idle
    }

    var isShowingCaption: Bool {
        switch outcome {
        case .fired, .matched, .unrecognised, .ambiguous: true
        case nil: zone != nil && zone != .canvas
        }
    }

    private var idle: PadCaption { PadCaption(symbol: "hand.point.up", title: layout.displayName) }

    private func button(_ index: Int) -> PadCaption {
        guard layout.buttons.indices.contains(index) else { return idle }
        let action = layout.buttons[index].action
        return PadCaption(symbol: action.symbol, title: action.title)
    }

    private var reading: String? {
        if let level { return level.formatted(.percent.precision(.fractionLength(0))) }
        return travel == 0 ? nil : travel.formatted(.number.sign(strategy: .always()))
    }
}

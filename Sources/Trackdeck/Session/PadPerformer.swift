import TrackdeckCore
import TrackdeckSystem

@MainActor
protocol PadPerformer: AnyObject {
    func run(_ action: PadAction)
    func step(_ function: SliderFunction, by steps: Int)
    func level(of function: SliderFunction) -> Double?
}

extension ActionRunner: PadPerformer {}

@MainActor
final class PracticePerformer: PadPerformer {
    private var levels: [SliderFunction: Double] = [.volume: 0.5, .brightness: 0.75, .keyboardBrightness: 0.25]

    func run(_ action: PadAction) {}

    func step(_ function: SliderFunction, by steps: Int) {
        guard let level = levels[function] else { return }
        levels[function] = min(1, max(0, level + Double(steps) / Double(max(1, function.detents))))
    }

    func level(of function: SliderFunction) -> Double? { levels[function] }
}

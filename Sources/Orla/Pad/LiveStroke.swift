import OrlaCore
import SwiftUI

struct LiveStroke: View {
    let live: PadLive
    var isFitted = false

    var body: some View {
        Canvas { context, size in
            let geometry = PadGeometry(size: size)
            let weight = size.width > 320 ? 4.0 : 2.5
            let room = CGRect(origin: .zero, size: size).insetBy(dx: weight * 2, dy: weight * 2)
            let points = isFitted
                ? Stroke(points: live.stroke).fitted(in: room, surface: live.surface)
                : live.stroke.map(geometry.point)
            guard points.count > 1 else { return }
            let path = Path.tracing(points)
            func line(_ width: Double, dash: [CGFloat] = []) -> StrokeStyle {
                StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash)
            }
            switch live.outcome {
            case .matched(let shape):
                let bounds = path.boundingRect
                for sample in shape.samples {
                    let traced = Path.tracing(sample.fitted(in: bounds, surface: live.surface))
                    context.stroke(traced, with: .color(Ice.line.opacity(0.4)), style: line(weight * 0.7))
                }
                context.stroke(path, with: .color(Ice.line), style: line(weight))
            case .unrecognised, .ambiguous:
                context.stroke(path, with: .color(Ice.alert), style: line(weight, dash: [weight, weight * 2.6]))
            default:
                context.stroke(path, with: .color(Ice.live), style: line(weight * 3))
                context.stroke(path, with: .color(Ice.onLive), style: line(weight))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

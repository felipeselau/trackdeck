import TrackdeckCore
import SwiftUI

struct LiveStroke: View {
    let live: PadLive

    var body: some View {
        if live.zone == .canvas, live.outcome == nil {
            Canvas { context, size in
                let points = live.stroke.map(PadGeometry(size: size).point)
                context.trace(points, weight: size.width > 340 ? 6 : 5)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

struct FittedStroke: View {
    let live: PadLive
    var weight = 3.0

    var body: some View {
        Canvas { context, size in
            let room = CGRect(origin: .zero, size: size).insetBy(dx: weight * 1.5, dy: weight * 1.5)
            let points = Stroke(points: live.stroke).fitted(in: room, surface: live.surface)
            guard points.count > 1 else { return }
            let path = Path.tracing(points)
            switch live.outcome {
            case .matched(let shape):
                let bounds = path.boundingRect
                for sample in shape.samples {
                    let taught = Path.tracing(sample.fitted(in: bounds, surface: live.surface))
                    context.stroke(taught, with: .color(.primary.opacity(0.28)), style: .pen(weight * 0.6))
                }
                context.trace(points, weight: weight * 1.25)
            case .unrecognised, .ambiguous:
                context.stroke(path, with: .color(.red), style: .pen(weight, dash: [weight, weight * 2.4]))
            default:
                context.trace(points, weight: weight * 1.25)
            }
        }
        .accessibilityHidden(true)
    }
}

extension GraphicsContext {
    func trace(_ points: [CGPoint], weight: Double) {
        guard points.count > 1 else { return }
        let path = Path.tracing(points)
        stroke(path, with: .color(.accentColor), style: .pen(weight))
        if environment.colorScheme == .dark { stroke(path, with: .color(.white.opacity(0.85)), style: .pen(weight * 0.3)) }
    }
}

extension StrokeStyle {
    static func pen(_ width: Double, dash: [CGFloat] = []) -> StrokeStyle {
        StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round, dash: dash)
    }
}

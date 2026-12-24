import OrlaCore
import SwiftUI

extension Path {
    static func tracing(_ points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 2 else {
            if let last = points.last { path.addLine(to: last) }
            return path
        }
        for index in 1 ..< points.count - 1 {
            let here = points[index]
            let next = points[index + 1]
            path.addQuadCurve(to: CGPoint(x: (here.x + next.x) / 2, y: (here.y + next.y) / 2), control: here)
        }
        path.addLine(to: points[points.count - 1])
        return path
    }
}

extension Stroke {
    func fitted(in rect: CGRect, surface: PadSurface) -> [CGPoint] {
        let raw = points.map { CGPoint(x: $0.x * surface.width, y: (1 - $0.y) * surface.height) }
        let xs = raw.map(\.x)
        let ys = raw.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { return [] }
        let scale = min(rect.width / max(maxX - minX, 1), rect.height / max(maxY - minY, 1))
        let left = rect.midX - (maxX - minX) * scale / 2
        let top = rect.midY - (maxY - minY) * scale / 2
        return raw.map { CGPoint(x: left + ($0.x - minX) * scale, y: top + ($0.y - minY) * scale) }
    }
}

struct TracingView: View {
    let samples: [Stroke]
    var surface = PadSurface.builtIn
    var color = Ice.line
    var width = 2.0
    var showsStart = true

    var body: some View {
        Canvas { context, size in
            let inset = width * 2 + 1
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: inset, dy: inset)
            let style = StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round)
            for (index, sample) in samples.enumerated() {
                let points = sample.fitted(in: rect, surface: surface)
                let isLast = index == samples.count - 1
                context.stroke(.tracing(points), with: .color(color.opacity(isLast ? 1 : 0.38)), style: style)
                if isLast, showsStart, let start = points.first {
                    let radius = width * 1.7
                    let dot = CGRect(x: start.x - radius, y: start.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: dot), with: .color(color))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

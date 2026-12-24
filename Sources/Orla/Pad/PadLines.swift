import OrlaCore
import SwiftUI

struct PadLines: View {
    let regions: [PadRegion]
    let selection: PadZone?

    var body: some View {
        Canvas { context, size in
            let weight = size.width > 320 ? 2.5 : 1.5
            for region in regions where region.zone != .canvas && region.isOn {
                context.stroke(Path(region.rect), with: .color(Ice.line), lineWidth: weight)
            }
            for region in regions where !region.isOn && region.zone != selection {
                context.stroke(
                    Path(region.rect.insetBy(dx: 5, dy: 5)), with: .color(Ice.line),
                    style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])
                )
            }
            for region in regions where region.isOn {
                guard case .slider(let edge) = region.zone else { continue }
                context.stroke(ticks(edge, region.rect), with: .color(Ice.line.opacity(0.55)), lineWidth: 1)
            }
            if selection == .canvas, let canvas = regions.first(where: { $0.zone == .canvas }) {
                context.stroke(Path(canvas.rect.insetBy(dx: 3, dy: 3)), with: .color(Ice.line), lineWidth: weight + 1)
            }
        }
        .accessibilityHidden(true)
    }

    private func ticks(_ edge: PadEdge, _ rect: CGRect) -> Path {
        var path = Path()
        let isVertical = edge != .bottom
        let depth = (isVertical ? rect.width : rect.height) * 0.12
        for step in 1 ..< 16 {
            let part = CGFloat(step) / 16
            let length = step % 4 == 0 ? depth * 1.8 : depth
            switch edge {
            case .left:
                path.move(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * part))
                path.addLine(to: CGPoint(x: rect.maxX - length, y: rect.minY + rect.height * part))
            case .right:
                path.move(to: CGPoint(x: rect.minX, y: rect.minY + rect.height * part))
                path.addLine(to: CGPoint(x: rect.minX + length, y: rect.minY + rect.height * part))
            case .bottom:
                path.move(to: CGPoint(x: rect.minX + rect.width * part, y: rect.minY))
                path.addLine(to: CGPoint(x: rect.minX + rect.width * part, y: rect.minY + length))
            }
        }
        return path
    }
}

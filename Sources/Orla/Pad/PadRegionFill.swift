import OrlaCore
import SwiftUI

struct PadRegionFill: View {
    let region: PadRegion
    let layout: PadLayout
    let live: PadLive?
    let isSelected: Bool

    var body: some View {
        ZStack {
            if !region.isOn { Hatching().stroke(Ice.softInk.opacity(0.28), lineWidth: 1).clipped().padding(5) }
            if isSelected { region.zone == .canvas ? Ice.line.opacity(0.09) : Ice.line }
            if let live, live.zone == region.zone { liveFill(live) }
        }
    }

    @ViewBuilder
    private func liveFill(_ live: PadLive) -> some View {
        switch region.zone {
        case .button: Ice.live
        case .canvas: Color.clear
        case .slider(let edge):
            ZStack {
                Ice.sheet
                Ice.live.opacity(0.25)
                SliderReading(edge: edge, level: live.level, position: live.position)
            }
        }
    }
}

struct SliderReading: View {
    let edge: PadEdge
    let level: Double?
    let position: Double

    var body: some View {
        GeometryReader { proxy in
            let isVertical = edge != .bottom
            let length = isVertical ? proxy.size.height : proxy.size.width
            if let level {
                LevelShape(edge: edge, level: level).fill(Ice.live)
            } else {
                let mark = min(max(position, 0.06), 0.94) * length
                Ice.live
                    .frame(width: isVertical ? nil : length * 0.12, height: isVertical ? length * 0.12 : nil)
                    .position(
                        x: isVertical ? proxy.size.width / 2 : mark,
                        y: isVertical ? length - mark : proxy.size.height / 2
                    )
            }
        }
    }
}

struct LevelShape: Shape {
    let edge: PadEdge
    let level: Double

    func path(in rect: CGRect) -> Path {
        if edge == .bottom {
            return Path(CGRect(x: rect.minX, y: rect.minY, width: rect.width * level, height: rect.height))
        }
        return Path(CGRect(x: rect.minX, y: rect.maxY - rect.height * level, width: rect.width, height: rect.height * level))
    }
}

struct Hatching: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        var start = rect.minX - rect.height
        while start < rect.maxX {
            path.move(to: CGPoint(x: start, y: rect.maxY))
            path.addLine(to: CGPoint(x: start + rect.height, y: rect.minY))
            start += 8
        }
        return path
    }
}

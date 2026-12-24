import TrackdeckCore
import SwiftUI

struct SliderPiece: View {
    let edge: PadEdge
    let layout: PadLayout
    let live: PadLive?
    let detail: PadFace.Detail
    let isSelected: Bool
    let size: CGSize

    private var function: SliderFunction? { layout.slider(on: edge) }
    var body: some View {
        ZStack {
            if function != nil, let live { SliderFill(edge: edge, live: live) }
            if let live, function != nil {
                SliderLabel(edge: edge, live: live, detail: detail) { label }
            } else {
                label.foregroundStyle(function == nil ? .secondary : .primary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(PieceGround(shape: PieceShape(), isOn: function != nil, isSelected: isSelected))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var label: some View {
        let symbol = Image(systemName: function?.symbol ?? "plus")
        let name = function?.title ?? L("Add a slider")
        if detail == .symbols {
            symbol.font(.system(size: 14, weight: .semibold))
                .padding(edge == .bottom ? .leading : .bottom, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge == .bottom ? .leading : .bottom)
        } else if edge == .bottom {
            HStack(spacing: 8) {
                symbol.font(.system(size: 15, weight: .semibold))
                Text(name).font(.system(size: 13, weight: .medium)).lineLimit(1)
            }
        } else {
            VStack(spacing: 10) {
                if size.height > 150 {
                    Text(name)
                        .font(.system(size: 13, weight: .medium)).lineLimit(1).minimumScaleFactor(0.85)
                        .frame(width: size.height - 92).rotationEffect(.degrees(-90))
                        .frame(width: 18, height: size.height - 92)
                }
                symbol.font(.system(size: 16, weight: .semibold)).frame(height: 18)
            }
        }
    }
}

private extension PadLive {
    func isSliding(_ edge: PadEdge) -> Bool { zone == .slider(edge) }

    func mark(on edge: PadEdge) -> ClosedRange<Double>? {
        let isSliding = isSliding(edge)
        if let level = isSliding ? level : levels[edge] { return 0 ... min(1, max(0, level)) }
        guard isSliding else { return nil }
        let middle = min(max(position, 0.09), 0.91)
        return middle - 0.09 ... middle + 0.09
    }
}

private struct SliderFill: View {
    let edge: PadEdge
    let live: PadLive

    var body: some View {
        if let mark = live.mark(on: edge) {
            let color = live.isSliding(edge) ? Color.accentColor : Color.veil.opacity(0.17)
            if mark.lowerBound > 0 {
                LevelShape(edge: edge, range: mark, corner: 40).fill(color)
            } else {
                PieceShape().fill(LinearGradient(
                    stops: [.init(color: color, location: mark.upperBound), .init(color: color.opacity(0), location: mark.upperBound)],
                    startPoint: edge == .bottom ? .leading : .bottom, endPoint: edge == .bottom ? .trailing : .top
                ))
            }
        }
    }
}

private struct SliderLabel<Label: View>: View {
    let edge: PadEdge
    let live: PadLive
    let detail: PadFace.Detail
    @ViewBuilder let label: Label

    var body: some View {
        if live.isSliding(edge), let mark = live.mark(on: edge) {
            if detail == .symbols {
                label.foregroundStyle(mark.contains(0.12) ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            } else {
                label.foregroundStyle(.primary)
                label.foregroundStyle(.white).mask { LevelShape(edge: edge, range: mark) }
            }
        } else {
            label.foregroundStyle(.primary)
        }
    }
}

struct LevelShape: Shape {
    let edge: PadEdge
    let range: ClosedRange<Double>
    var corner: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let length = range.upperBound - range.lowerBound
        if edge == .bottom {
            return bar(CGRect(x: rect.minX + rect.width * range.lowerBound, y: rect.minY, width: rect.width * length, height: rect.height))
        }
        return bar(CGRect(x: rect.minX, y: rect.maxY - rect.height * range.upperBound, width: rect.width, height: rect.height * length))
    }

    private func bar(_ rect: CGRect) -> Path { PieceShape(corner: corner).path(in: rect) }
}

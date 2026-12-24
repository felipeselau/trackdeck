import TrackdeckCore
import SwiftUI

struct CanvasPiece: View {
    let layout: PadLayout
    let live: PadLive?
    let detail: PadFace.Detail
    let isSelected: Bool
    let size: CGSize
    let examples: [ShapeBinding]

    private var shape: PieceShape {
        PieceShape(corner: size.width / (1 - 2 * ZoneMap.sliderWidth) * ZoneMap.sliderWidth / 2)
    }

    private var isEditor: Bool { detail == .names }

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(PieceGround(shape: shape, isOn: layout.isCanvasEnabled || !isEditor || live?.isShowingCaption == true, isSelected: isSelected))
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        if let live, live.isShowingCaption {
            Readout(live: live, scale: size.width > 320 ? 1.5 : 1)
        } else if live?.zone == .canvas {
            Color.clear
        } else if !layout.isCanvasEnabled {
            Text(isEditor ? L("Shapes are off") : layout.displayName).font(.system(size: 13)).foregroundStyle(.secondary)
        } else if !layout.shapes.isEmpty {
            tracings(layout.shapes)
        } else if !examples.isEmpty {
            VStack(spacing: 10) {
                Text(L("Examples of shapes")).font(.callout.weight(.medium)).foregroundStyle(.secondary)
                tracings(examples)
            }
        } else if isEditor {
            VStack(spacing: 4) {
                Text(L("Draw shapes here")).font(.system(size: 13, weight: .medium))
                Text(L("None taught yet")).font(.callout).foregroundStyle(.secondary)
            }
        } else {
            Text(layout.displayName).font(.system(size: 13, weight: .medium)).foregroundStyle(.secondary)
        }
    }

    private func tracings(_ shapes: [ShapeBinding]) -> some View {
        let shown = Array(shapes.prefix(8))
        let columns = shown.count > 4 ? (shown.count + 1) / 2 : shown.count
        let cell = min(86, (size.width - 28) / CGFloat(max(1, columns)))
        let side = min(shown.count > 4 ? 34 : 52, cell - 12, size.height * 0.46)
        return VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: shown.count, by: max(1, columns))), id: \.self) { start in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(shown[start ..< min(start + columns, shown.count)]) { shape in
                        VStack(spacing: 3) {
                            TracingView(samples: shape.samples, color: .primary.opacity(isEditor ? 0.85 : 0.5), width: 2)
                                .frame(width: side, height: side)
                            if isEditor { Text(shape.name).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1) }
                        }
                        .frame(width: cell)
                    }
                }
            }
            if !isEditor {
                Text(layout.displayName).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary).lineLimit(1)
            }
        }
    }
}

struct Readout: View {
    let live: PadLive
    let scale: CGFloat

    var body: some View {
        let caption = live.caption
        VStack(spacing: 3 * scale) {
            picture(caption)
            Text(caption.title)
                .font(.system(size: 13 * min(scale, 1.2), weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            if hasStroke, let value = caption.value {
                Text(value).font(.system(size: 11 * min(scale, 1.15))).foregroundStyle(.secondary).lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .transition(.opacity)
    }

    private var hasStroke: Bool { live.stroke.count > 1 }

    @ViewBuilder
    private func picture(_ caption: PadCaption) -> some View {
        if hasStroke {
            FittedStroke(live: live, weight: 3 * scale).frame(width: 92 * scale, height: 54 * scale)
        } else if let value = caption.value {
            Text(value).font(.system(size: 32 * scale, weight: .semibold, design: .rounded)).monospacedDigit()
        } else {
            Image(systemName: caption.symbol).font(.system(size: 24 * scale, weight: .medium)).frame(height: 34 * scale)
        }
    }
}

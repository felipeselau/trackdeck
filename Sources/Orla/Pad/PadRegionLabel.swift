import OrlaCore
import SwiftUI

struct PadRegionLabel: View {
    enum Tone { case plain, selected, live, overLevel(PadEdge, Double) }

    let region: PadRegion
    let layout: PadLayout
    let detail: PadFace.Detail
    let tone: Tone
    let showsShapes: Bool

    var body: some View {
        ZStack {
            filled(ink)
            if case .overLevel(let edge, let level) = tone {
                filled(Ice.onLive).mask { LevelShape(edge: edge, level: level) }
            }
        }
        .accessibilityHidden(true)
    }

    private func filled(_ color: Color) -> some View {
        content.foregroundStyle(color).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private var content: some View {
        switch region.zone {
        case .slider(let edge): slider(edge, layout.slider(on: edge))
        case .button(let index): button(layout.buttons.indices.contains(index) ? layout.buttons[index].action : nil)
        case .canvas:
            if detail == .names { CanvasLabel(layout: layout, showsShapes: showsShapes, width: region.rect.width) }
        }
    }

    @ViewBuilder
    private func slider(_ edge: PadEdge, _ function: SliderFunction?) -> some View {
        let symbol = function?.symbol ?? "plus"
        let name = function?.title ?? L("Off")
        if detail == .symbols {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
        } else if edge == .bottom {
            HStack(spacing: 8) {
                Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
                Text(name).font(.system(size: 13, weight: .medium)).lineLimit(1)
            }
            .padding(.top, 6)
        } else {
            VStack(spacing: 10) {
                Text(name)
                    .font(.system(size: 13, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(width: region.rect.height - 76)
                    .rotationEffect(.degrees(-90))
                    .frame(width: 18, height: region.rect.height - 76)
                Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).frame(height: 18)
            }
        }
    }

    @ViewBuilder
    private func button(_ action: PadAction?) -> some View {
        let symbol = action?.symbol ?? "plus"
        if detail == .symbols {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
        } else if region.rect.width < 58 {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
        } else {
            VStack(spacing: region.rect.height < 60 ? 3 : 6) {
                Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).frame(height: 20)
                Text(action?.title ?? L("Add a button"))
                    .font(.system(size: region.rect.width < 76 ? 10 : 12, weight: .medium))
                    .multilineTextAlignment(.center)
                    .lineLimit(region.rect.height < 60 ? 1 : 2)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 4)
        }
    }

    private var ink: Color {
        switch tone {
        case .selected: Ice.onLine
        case .live: Ice.onLive
        case .plain: region.isOn ? Ice.ink : Ice.softInk
        case .overLevel: Ice.ink
        }
    }
}

struct CanvasLabel: View {
    let layout: PadLayout
    let showsShapes: Bool
    let width: CGFloat

    var body: some View {
        if !layout.isCanvasEnabled {
            Text(L("Shapes are off")).font(.system(size: 13)).softText()
        } else if !showsShapes {
            Color.clear
        } else if layout.shapes.isEmpty {
            VStack(spacing: 4) {
                Text(L("Draw shapes here")).font(.system(size: 13, weight: .medium)).foregroundStyle(Ice.ink)
                Text(L("None taught yet")).font(.system(size: 12)).softText()
            }
        } else {
            tracings
        }
    }

    private var tracings: some View {
        let shown = Array(layout.shapes.prefix(8))
        let columns = shown.count > 4 ? (shown.count + 1) / 2 : shown.count
        let cell = min(86, (width - 16) / CGFloat(max(1, columns)))
        let side = min(shown.count > 4 ? 34 : 52, cell - 12)
        return VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: shown.count, by: max(1, columns))), id: \.self) { start in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(shown[start ..< min(start + columns, shown.count)]) { shape in
                        VStack(spacing: 3) {
                            TracingView(samples: shape.samples).frame(width: side, height: side)
                            Text(shape.name).font(.system(size: 11)).softText().lineLimit(1)
                        }
                        .frame(width: cell)
                    }
                }
            }
        }
    }
}

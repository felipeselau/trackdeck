import OrlaCore
import SwiftUI

struct PadRegionLabel: View {
    enum Tone { case plain, selected, live, overLevel(PadEdge, Double) }

    let region: PadRegion
    let layout: PadLayout
    let detail: PadFace.Detail
    let tone: Tone
    let showsShapes: Bool
    var examples: [ShapeBinding] = []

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
        case .button(let index):
            button(layout.buttons.indices.contains(index) ? layout.buttons[index].action : nil, textSize: rowTextSize(from: index))
        case .canvas:
            CanvasLabel(
                layout: layout, showsShapes: showsShapes, showsText: detail == .names,
                width: region.rect.width, examples: examples
            )
        }
    }

    @ViewBuilder
    private func slider(_ edge: PadEdge, _ function: SliderFunction?) -> some View {
        let symbol = function?.symbol ?? "plus"
        let name = function?.title ?? L("Add a slider")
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
                    .minimumScaleFactor(0.85)
                    .frame(width: region.rect.height - 76)
                    .rotationEffect(.degrees(-90))
                    .frame(width: 18, height: region.rect.height - 76)
                Image(systemName: symbol).font(.system(size: 15, weight: .semibold)).frame(height: 18)
            }
        }
    }

    @ViewBuilder
    private func button(_ action: PadAction?, textSize: CGFloat?) -> some View {
        let symbol = action?.symbol ?? "plus"
        if detail == .symbols {
            Image(systemName: symbol).font(.system(size: 13, weight: .semibold))
        } else if let size = textSize {
            VStack(spacing: LabelFit.spacing) {
                Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).frame(height: 20)
                Text(action?.title ?? L("Add a button"))
                    .font(.system(size: size, weight: .medium))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .padding(.horizontal, LabelFit.margin)
        } else {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
        }
    }

    private func rowTextSize(from index: Int) -> CGFloat? {
        let frames = ZoneMap(layout: layout).buttonFrames()
        guard frames.indices.contains(index), frames.count == layout.buttons.count, frames[index].width > 0 else {
            return LabelFit.size(for: L("Add a button"), in: region.rect.size)
        }
        let scale = region.rect.width / frames[index].width
        let sizes = zip(layout.buttons, frames).map { button, frame in
            LabelFit.size(for: button.action.title, in: CGSize(width: frame.width * scale, height: region.rect.height))
        }
        return sizes.contains(nil) ? nil : sizes.compactMap { $0 }.min()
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

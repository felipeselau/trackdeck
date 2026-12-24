import OrlaCore
import SwiftUI

struct IndicatorChoice: View {
    let style: IndicatorStyle
    let layout: PadLayout
    let isSelected: Bool
    let choose: () -> Void

    var body: some View {
        Button(action: choose) {
            VStack(spacing: 8) {
                picture
                    .frame(width: 128, height: 84)
                    .background(Ice.panel, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(isSelected ? Ice.line : Ice.hairline, lineWidth: isSelected ? 3 : 1)
                    }
                Text(title).font(.system(size: 13, weight: isSelected ? .semibold : .regular))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var title: String {
        switch style {
        case .fullPad: L("Whole pad")
        case .minimal: L("One line")
        case .hidden: L("Nothing")
        }
    }

    @ViewBuilder
    private var picture: some View {
        switch style {
        case .fullPad:
            PadLinesOnly(layout: layout).frame(width: 88, height: 54)
        case .minimal:
            LevelBar(level: 0.6).frame(width: 88)
        case .hidden:
            Image(systemName: "eye.slash").font(.system(size: 20)).softText()
        }
    }
}

struct PadLinesOnly: View {
    let layout: PadLayout

    var body: some View {
        GeometryReader { proxy in
            let regions = PadGeometry(size: proxy.size).regions(of: layout, showsOffZones: false)
            Canvas { context, _ in
                for region in regions where region.zone != .canvas {
                    context.stroke(Path(region.rect), with: .color(Ice.line), lineWidth: 1)
                }
            }
            .background(Ice.sheet)
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Ice.line, lineWidth: 1.5))
        }
        .accessibilityHidden(true)
    }
}

import TrackdeckCore
import SwiftUI

struct IndicatorChoice: View {
    let style: IndicatorStyle
    let layout: PadLayout
    let isSelected: Bool
    let choose: () -> Void

    private let outline = RoundedRectangle(cornerRadius: 12, style: .continuous)

    var body: some View {
        Button(action: choose) {
            VStack(spacing: 7) {
                ZStack {
                    Backdrop()
                    picture
                }
                .frame(width: 132, height: 86)
                .clipShape(outline)
                .overlay { outline.strokeBorder(.primary.opacity(0.12)) }
                .padding(4)
                .overlay {
                    if isSelected { RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.accentColor, lineWidth: 3) }
                }
                Text(title).fontWeight(isSelected ? .semibold : .regular)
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
            PadSketch(layout: layout).frame(width: 84, height: 52)
        case .minimal:
            LevelBar(level: 0.6, position: 0)
                .padding(.horizontal, 10)
                .frame(width: 78, height: 20)
                .background(Capsule().fill(.background.opacity(0.85)))
                .padding(.bottom, 10)
                .frame(maxHeight: .infinity, alignment: .bottom)
        case .hidden:
            Image(systemName: "eye.slash").font(.system(size: 20, weight: .medium))
        }
    }
}

struct PadSketch: View {
    let layout: PadLayout
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in
            let geometry = PadGeometry(size: proxy.size)
            ForEach(geometry.regions(of: layout, showsOffZones: false)) { region in
                PieceShape(corner: region.zone == .canvas ? 6 : nil)
                    .fill(.white.opacity(scheme == .dark ? 0.3 : 0.85))
                    .placed(region.rect.insetBy(dx: 1.25, dy: 1.25))
            }
        }
        .accessibilityHidden(true)
    }
}

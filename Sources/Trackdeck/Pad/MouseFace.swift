import TrackdeckCore
import SwiftUI

enum MouseGeometry {
    static func unit(_ spot: MouseSpot) -> CGRect {
        switch spot {
        case .drag(.up): CGRect(x: 0.31, y: 0, width: 0.38, height: 0.3)
        case .drag(.down): CGRect(x: 0.31, y: 0.7, width: 0.38, height: 0.3)
        case .drag(.left): CGRect(x: 0, y: 0.3, width: 0.31, height: 0.4)
        case .drag(.right): CGRect(x: 0.69, y: 0.3, width: 0.31, height: 0.4)
        case .click: CGRect(x: 0.31, y: 0.3, width: 0.38, height: 0.4)
        }
    }

    static func rect(_ spot: MouseSpot, in size: CGSize) -> CGRect {
        let unit = unit(spot)
        return CGRect(
            x: unit.minX * size.width, y: unit.minY * size.height,
            width: unit.width * size.width, height: unit.height * size.height
        )
    }
}

struct MouseFace: View {
    let mouse: MouseGestures
    var live: PadLive?
    var selection: MouseSpot?
    var detail = PadFace.Detail.names

    var body: some View {
        GeometryReader { proxy in
            let geometry = PadGeometry(size: proxy.size)
            GlassGroup(spacing: 4) {
                ZStack(alignment: .topLeading) {
                    if geometry.isDrawable {
                        ForEach(MouseSpot.allCases, id: \.self) { spot in
                            let rect = geometry.piece(MouseGeometry.rect(spot, in: proxy.size))
                            piece(spot, rect.size).placed(rect)
                        }
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
        }
    }

    @ViewBuilder
    private func piece(_ spot: MouseSpot, _ size: CGSize) -> some View {
        if spot == .click, let live {
            MouseCaption(caption: live.caption)
        } else {
            MousePiece(
                spot: spot, action: mouse.action(at: spot), isAimed: isAimed(spot), isFired: isFired(spot),
                isSelected: selection == spot, detail: detail, size: size
            )
        }
    }

    private func isAimed(_ spot: MouseSpot) -> Bool { live?.heading.map(MouseSpot.drag) == spot }

    private func isFired(_ spot: MouseSpot) -> Bool {
        if case .dragged(let direction) = live?.outcome { spot == .drag(direction) } else { false }
    }
}

private struct MouseCaption: View {
    let caption: PadCaption

    var body: some View {
        Text(caption.title)
            .font(.system(size: 13, weight: .semibold))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glass(in: PieceShape(corner: 20))
            .accessibilityHidden(true)
    }
}

private struct MousePiece: View {
    let spot: MouseSpot
    let action: PadAction?
    let isAimed: Bool
    let isFired: Bool
    let isSelected: Bool
    let detail: PadFace.Detail
    let size: CGSize

    private var title: String { action?.title ?? L("Ordinary click") }

    var body: some View {
        let shape = PieceShape(corner: 20)
        VStack(spacing: LabelFit.spacing) {
            Image(systemName: isFired ? "checkmark" : action?.symbol ?? "computermouse")
                .font(.system(size: 17, weight: .semibold)).frame(height: 20)
            if detail == .names, let text = LabelFit.size(for: title, in: size) {
                Text(title).font(.system(size: text, weight: .medium)).multilineTextAlignment(.center).lineLimit(2)
            }
        }
        .padding(.horizontal, LabelFit.margin)
        .foregroundStyle(isFired ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.veil.opacity(isAimed ? 0.24 : 0), in: shape)
        .modifier(PieceGround(shape: shape, tone: isFired ? .accent : .plain, isOn: action != PadAction.none, isSelected: isSelected))
        .accessibilityHidden(true)
    }
}

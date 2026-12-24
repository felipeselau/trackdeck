import TrackdeckCore
import SwiftUI

struct ButtonPiece: View {
    let index: Int
    let layout: PadLayout
    let live: PadLive?
    let detail: PadFace.Detail
    let isSelected: Bool
    let size: CGSize
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    private var action: PadAction? { layout.buttons.indices.contains(index) ? layout.buttons[index].action : nil }
    private var isPressed: Bool { live?.zone == .button(index) && !isFired }
    private var isFired: Bool { live?.firedButton == index }

    var body: some View {
        label
            .foregroundStyle(isFired ? AnyShapeStyle(.white) : AnyShapeStyle(action == nil ? .secondary : .primary))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.veil.opacity(isPressed ? 0.24 : 0), in: PieceShape())
            .modifier(PieceGround(
                shape: PieceShape(), tone: isFired ? .accent : .plain, isOn: action != nil, isSelected: isSelected
            ))
            .padding(.horizontal, isPressed && !reducesMotion ? size.width * 0.04 : 0)
            .padding(.vertical, isPressed && !reducesMotion ? size.height * 0.04 : 0)
            .animation(reducesMotion ? nil : .snappy(duration: 0.16), value: isPressed)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var label: some View {
        let symbol = Image(systemName: isFired ? "checkmark" : action?.symbol ?? "plus")
        if detail == .symbols {
            symbol.font(.system(size: 15, weight: .semibold))
        } else if let textSize = LabelFit.rowSize(for: layout, at: index, in: size) {
            VStack(spacing: LabelFit.spacing) {
                symbol.font(.system(size: 17, weight: .semibold)).frame(height: 20)
                Text(action?.title ?? L("Add a button"))
                    .font(.system(size: textSize, weight: .medium)).multilineTextAlignment(.center).lineLimit(2)
            }
            .padding(.horizontal, LabelFit.margin)
        } else {
            symbol.font(.system(size: 17, weight: .semibold))
        }
    }
}

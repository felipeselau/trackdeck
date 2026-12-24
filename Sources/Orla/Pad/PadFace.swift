import OrlaCore
import SwiftUI

struct PadFace: View {
    enum Detail { case names, symbols }

    let layout: PadLayout
    var live: PadLive?
    var selection: PadZone?
    var detail = Detail.names
    var showsOffZones = false
    var examples: [ShapeBinding] = []

    var body: some View {
        GeometryReader { proxy in
            let geometry = PadGeometry(size: proxy.size)
            let regions = geometry.regions(of: layout, showsOffZones: showsOffZones)
            GlassGroup(spacing: 4) {
                ZStack(alignment: .topLeading) {
                    ForEach(regions) { region in
                        piece(region).placed(geometry.piece(region.rect))
                    }
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
            }
            if let live { LiveStroke(live: live) }
        }
    }

    @ViewBuilder
    private func piece(_ region: PadRegion) -> some View {
        let isSelected = selection == region.zone
        switch region.zone {
        case .slider(let edge):
            SliderPiece(edge: edge, layout: layout, live: live, detail: detail, isSelected: isSelected, size: region.rect.size)
        case .button(let index):
            ButtonPiece(index: index, layout: layout, live: live, detail: detail, isSelected: isSelected, size: region.rect.size)
        case .canvas:
            CanvasPiece(layout: layout, live: live, detail: detail, isSelected: isSelected, size: region.rect.size, examples: examples)
        }
    }
}

struct PieceShape: InsettableShape {
    var corner: CGFloat?
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let room = rect.insetBy(dx: inset, dy: inset)
        let limit = min(room.width, room.height) / 2
        let radius = corner.map { min(max(0, $0 - inset), limit) } ?? limit
        return Path(roundedRect: room, cornerRadius: max(0, radius), style: .continuous)
    }

    func inset(by amount: CGFloat) -> PieceShape { PieceShape(corner: corner, inset: inset + amount) }
}

struct PieceGround: ViewModifier {
    let shape: PieceShape
    var tone = GlassTone.plain
    let isOn: Bool
    let isSelected: Bool

    func body(content: Content) -> some View {
        Group {
            if isOn {
                content.glass(tone, in: shape)
            } else {
                content.background {
                    shape.strokeBorder(.primary.opacity(0.55), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [5, 5]))
                }
            }
        }
        .overlay {
            if isSelected { shape.inset(by: -3).strokeBorder(Color.accentColor, lineWidth: 3) }
        }
    }
}

extension View {
    func placed(_ rect: CGRect) -> some View {
        frame(width: max(0, rect.width), height: max(0, rect.height)).offset(x: rect.minX, y: rect.minY)
    }
}

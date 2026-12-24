import OrlaCore
import SwiftUI

struct PadFace: View {
    enum Detail { case names, symbols }

    let layout: PadLayout
    var live: PadLive?
    var selection: PadZone?
    var detail = Detail.names
    var showsOffZones = false
    var showsShapes = true
    var examples: [ShapeBinding] = []

    var body: some View {
        GeometryReader { proxy in
            let geometry = PadGeometry(size: proxy.size)
            let regions = geometry.regions(of: layout, showsOffZones: showsOffZones)
            let corner = proxy.size.width * 0.045
            ZStack(alignment: .topLeading) {
                Ice.sheet
                ForEach(regions) { region in
                    PadRegionFill(region: region, layout: layout, live: live, isSelected: isMarked(region.zone))
                        .placed(region.rect)
                }
                PadLines(regions: regions, selection: selection)
                ForEach(regions) { region in
                    PadRegionLabel(
                        region: region, layout: layout, detail: detail,
                        tone: tone(region.zone), showsShapes: showsShapes && !isBusy, examples: examples
                    )
                    .placed(region.rect)
                }
                if let live { LiveStroke(live: live) }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(Ice.line, lineWidth: detail == .names ? 2.5 : 1.5)
            }
        }
    }

    private func isMarked(_ zone: PadZone) -> Bool {
        selection == zone || live?.firedButton.map(PadZone.button) == zone
    }

    private var isBusy: Bool {
        guard let live else { return false }
        return !live.stroke.isEmpty || live.outcome != nil || live.zone != nil
    }

    private func tone(_ zone: PadZone) -> PadRegionLabel.Tone {
        if let live, live.zone == zone, zone != .canvas {
            if case .slider(let edge) = zone { return .overLevel(edge, live.level ?? 0) }
            return .live
        }
        return isMarked(zone) && zone != .canvas ? .selected : .plain
    }
}

extension View {
    func placed(_ rect: CGRect) -> some View {
        frame(width: rect.width, height: rect.height).offset(x: rect.minX, y: rect.minY)
    }
}

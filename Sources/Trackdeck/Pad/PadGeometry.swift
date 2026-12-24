import TrackdeckCore
import SwiftUI

struct PadRegion: Identifiable {
    let zone: PadZone
    let rect: CGRect
    let isOn: Bool
    var id: PadZone { zone }
}

struct PadGeometry {
    let size: CGSize

    func rect(_ unit: CGRect) -> CGRect {
        CGRect(
            x: unit.minX * size.width, y: (1 - unit.maxY) * size.height,
            width: unit.width * size.width, height: unit.height * size.height
        )
    }

    var gap: CGFloat { min(10, max(5, size.width * 0.018)) }

    var isDrawable: Bool { size.width >= 60 && size.height >= 40 }

    func piece(_ rect: CGRect) -> CGRect { rect.insetBy(dx: gap / 2, dy: gap / 2) }

    func point(_ point: PadPoint) -> CGPoint {
        CGPoint(x: point.x * size.width, y: (1 - point.y) * size.height)
    }

    func padPoint(_ location: CGPoint) -> PadPoint {
        PadPoint(
            x: min(1, max(0, location.x / size.width)),
            y: min(1, max(0, 1 - location.y / size.height))
        )
    }

    func regions(of layout: PadLayout, showsOffZones: Bool) -> [PadRegion] {
        let map = ZoneMap(layout: showsOffZones ? layout.withEveryZone : layout)
        var regions: [PadRegion] = []
        if showsOffZones || layout.isCanvasEnabled {
            regions.append(PadRegion(zone: .canvas, rect: rect(map.canvasFrame()), isOn: layout.isCanvasEnabled))
        }
        for edge in PadEdge.allCases {
            guard let frame = map.sliderFrame(edge) else { continue }
            regions.append(PadRegion(zone: .slider(edge), rect: rect(frame), isOn: layout.slider(on: edge) != nil))
        }
        for (index, frame) in map.buttonFrames().enumerated() {
            regions.append(PadRegion(zone: .button(index), rect: rect(frame), isOn: index < layout.buttons.count))
        }
        return regions
    }
}

extension PadLayout {
    var withEveryZone: PadLayout {
        var copy = self
        copy.left = left ?? .volume
        copy.right = right ?? .volume
        copy.bottom = bottom ?? .volume
        if buttons.isEmpty { copy.buttons = [PadButton(action: .none)] }
        copy.isCanvasEnabled = true
        return copy
    }
}

extension PadSurface {
    var ratio: CGFloat { width / height }
}

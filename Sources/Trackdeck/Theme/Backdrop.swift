import AppKit
import SwiftUI

struct Backdrop: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        if contrast == .increased {
            Color(nsColor: .windowBackgroundColor)
        } else {
            Canvas(opaque: true, rendersAsynchronously: false) { context, size in draw(context, size) }
        }
    }

    private struct Sheet {
        var lift: CGFloat
        var bend: CGFloat
        var top: UInt32
        var bottom: UInt32
    }

    private var sheets: [Sheet] {
        scheme == .dark
            ? [
                Sheet(lift: 0.2, bend: 0.2, top: 0x16356E, bottom: 0x0A1734),
                Sheet(lift: 0.44, bend: 0.24, top: 0x1D4796, bottom: 0x0B1D42),
                Sheet(lift: 0.72, bend: 0.2, top: 0x3A6CC8, bottom: 0x0F2856),
            ]
            : [
                Sheet(lift: 0.2, bend: 0.2, top: 0xD6E6FB, bottom: 0xB7D2F6),
                Sheet(lift: 0.44, bend: 0.24, top: 0xC3DAFA, bottom: 0x9CC1F2),
                Sheet(lift: 0.72, bend: 0.2, top: 0xDDE6FF, bottom: 0xAFCBF8),
            ]
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize) {
        let sky: [UInt32] = scheme == .dark ? [0x0C1B3C, 0x0A1328] : [0xF0F6FE, 0xD5E5FA]
        context.fill(Path(CGRect(origin: .zero, size: size)), with: shade(sky[0], sky[1], from: 0, to: size.height))
        for sheet in sheets {
            let top = size.height * sheet.lift
            context.fill(
                curve(sheet, size),
                with: shade(sheet.top, sheet.bottom, from: top - size.height * sheet.bend, to: size.height)
            )
        }
    }

    private func curve(_ sheet: Sheet, _ size: CGSize) -> Path {
        var path = Path()
        let start = size.height * (sheet.lift + sheet.bend)
        let end = size.height * (sheet.lift - sheet.bend)
        path.move(to: CGPoint(x: 0, y: start))
        path.addCurve(
            to: CGPoint(x: size.width, y: end),
            control1: CGPoint(x: size.width * 0.4, y: start), control2: CGPoint(x: size.width * 0.56, y: end)
        )
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.addLine(to: CGPoint(x: 0, y: size.height))
        path.closeSubpath()
        return path
    }

    private func shade(_ top: UInt32, _ bottom: UInt32, from start: CGFloat, to end: CGFloat) -> GraphicsContext.Shading {
        .linearGradient(
            Gradient(colors: [Color(hex: top), Color(hex: bottom)]),
            startPoint: CGPoint(x: 0, y: start), endPoint: CGPoint(x: 0, y: end)
        )
    }
}

extension Color {
    static let veil = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? .white : .black
    })

    init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255
        )
    }
}

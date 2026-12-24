import OrlaCore
import SwiftUI

struct CanvasLabel: View {
    let layout: PadLayout
    let showsShapes: Bool
    let showsText: Bool
    let width: CGFloat
    let examples: [ShapeBinding]

    var body: some View {
        if !layout.isCanvasEnabled {
            if showsText { Text(L("Shapes are off")).font(.system(size: 13)).softText() }
        } else if !showsShapes {
            Color.clear
        } else if !layout.shapes.isEmpty {
            tracings(layout.shapes)
        } else if !examples.isEmpty {
            VStack(spacing: 10) {
                Text(L("Examples of shapes")).font(.system(size: 12, weight: .medium)).softText()
                tracings(examples)
            }
        } else if showsText {
            VStack(spacing: 4) {
                Text(L("Draw shapes here")).font(.system(size: 13, weight: .medium)).foregroundStyle(Ice.ink)
                Text(L("None taught yet")).font(.system(size: 12)).softText()
            }
        }
    }

    private func tracings(_ shapes: [ShapeBinding]) -> some View {
        let shown = Array(shapes.prefix(8))
        let columns = shown.count > 4 ? (shown.count + 1) / 2 : shown.count
        let cell = min(86, (width - 16) / CGFloat(max(1, columns)))
        let side = min(shown.count > 4 ? 34 : 52, cell - 12)
        return VStack(spacing: 8) {
            ForEach(Array(stride(from: 0, to: shown.count, by: max(1, columns))), id: \.self) { start in
                HStack(alignment: .top, spacing: 0) {
                    ForEach(shown[start ..< min(start + columns, shown.count)]) { shape in
                        VStack(spacing: 3) {
                            TracingView(samples: shape.samples, width: showsText ? 2 : 1.6).frame(width: side, height: side)
                            if showsText { Text(shape.name).font(.system(size: 11)).softText().lineLimit(1) }
                        }
                        .frame(width: cell)
                    }
                }
            }
        }
    }
}

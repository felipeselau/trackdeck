import TrackdeckCore
import SwiftUI

struct DrawingSheet: View {
    let draft: ShapeDraft
    let live: PadLive
    let surface: PadSurface
    let finish: (Stroke) -> Void
    @State private var drawn: [PadPoint] = []

    var body: some View {
        GeometryReader { proxy in
            let geometry = PadGeometry(size: proxy.size)
            let shape = PieceShape(corner: proxy.size.width * ZoneMap.sliderWidth / 2)
            ZStack {
                Canvas { context, size in draw(context, size) }
                if draft.samples.isEmpty, stroke.isEmpty {
                    VStack(spacing: 6) {
                        Text(L("Draw the shape here")).font(.title3.weight(.semibold))
                        Text(L("Three times, one over another")).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipShape(shape)
            .glass(in: shape)
            .overlay {
                if live.isActive { shape.inset(by: -3).strokeBorder(Color.accentColor, lineWidth: 3) }
            }
            .overlay(alignment: .bottom) { problem }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 1)
                    .onChanged { drawn.append(geometry.padPoint($0.location)) }
                    .onEnded { _ in
                        finish(Stroke(points: drawn))
                        drawn = []
                    }
            )
        }
        .accessibilityElement()
        .accessibilityLabel(L("Drawing area"))
        .accessibilityValue(L("%d of %d samples drawn", draft.samples.count, ShapeDraft.needed))
    }

    private var stroke: [PadPoint] { live.stroke.isEmpty ? drawn : live.stroke }

    @ViewBuilder
    private var problem: some View {
        if let text = draft.problem {
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .symbolRenderingMode(.multicolor)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .padding(16)
        }
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize) {
        let geometry = PadGeometry(size: size)
        for sample in draft.samples {
            let points = sample.points.map(geometry.point)
            context.stroke(.tracing(points), with: .color(.accentColor.opacity(0.45)), style: .pen(3.5))
            if let start = points.first {
                context.fill(Path(ellipseIn: CGRect(x: start.x - 6, y: start.y - 6, width: 12, height: 12)), with: .color(.accentColor))
            }
        }
        context.trace(stroke.map(geometry.point), weight: 7)
    }
}

struct SampleStrip: View {
    let draft: ShapeDraft
    let surface: PadSurface

    private let tile = RoundedRectangle(cornerRadius: 14, style: .continuous)

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0 ..< max(ShapeDraft.needed, draft.samples.count), id: \.self) { index in
                if draft.samples.indices.contains(index) { taken(index) } else { waiting(index) }
            }
        }
        .frame(height: 56)
    }

    private func taken(_ index: Int) -> some View {
        TracingView(samples: [draft.samples[index]], surface: surface)
            .padding(6)
            .frame(width: 56, height: 56)
            .background(.background.opacity(0.8), in: tile)
            .overlay(alignment: .topTrailing) {
                Button { draft.remove(at: index) } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .symbolRenderingMode(.hierarchical)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .offset(x: 7, y: -7)
                .help(L("Remove sample"))
                .accessibilityLabel(L("Remove sample %d", index + 1))
            }
    }

    private func waiting(_ index: Int) -> some View {
        tile
            .strokeBorder(.primary.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 5]))
            .overlay(Text("\(index + 1)"))
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
    }
}

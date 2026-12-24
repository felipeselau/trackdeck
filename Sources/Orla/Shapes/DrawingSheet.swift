import OrlaCore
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
            let corner = proxy.size.width * 0.045
            ZStack {
                Ice.sheet
                Canvas { context, size in draw(context, size) }
                if draft.samples.isEmpty, stroke.isEmpty {
                    VStack(spacing: 6) {
                        Text(L("Draw the shape here")).font(.system(size: 15, weight: .medium))
                        Text(L("Three times, one over another")).font(.system(size: 13)).softText()
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .strokeBorder(live.isActive ? Ice.live : Ice.line, lineWidth: live.isActive ? 5 : 2.5)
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
            Label(text, systemImage: "exclamationmark.triangle")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Ice.alert)
                .multilineTextAlignment(.center)
                .padding(16)
        }
    }

    private func draw(_ context: GraphicsContext, _ size: CGSize) {
        let geometry = PadGeometry(size: size)
        let style = StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
        for sample in draft.samples {
            let points = sample.points.map(geometry.point)
            context.stroke(.tracing(points), with: .color(Ice.line.opacity(0.42)), style: style)
            if let start = points.first {
                context.fill(Path(ellipseIn: CGRect(x: start.x - 5, y: start.y - 5, width: 10, height: 10)), with: .color(Ice.line))
            }
        }
        guard stroke.count > 1 else { return }
        let path = Path.tracing(stroke.map(geometry.point))
        context.stroke(path, with: .color(Ice.live), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
        context.stroke(path, with: .color(Ice.onLive), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
    }
}

struct SampleStrip: View {
    let draft: ShapeDraft
    let surface: PadSurface

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0 ..< max(ShapeDraft.needed, draft.samples.count), id: \.self) { index in
                if draft.samples.indices.contains(index) { taken(index) } else { waiting(index) }
            }
            Spacer(minLength: 0)
        }
        .frame(height: 56)
    }

    private func taken(_ index: Int) -> some View {
        TracingView(samples: [draft.samples[index]], surface: surface)
            .padding(6)
            .frame(width: 56, height: 56)
            .sheetBox()
            .overlay(alignment: .topTrailing) {
                Button { draft.remove(at: index) } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(Ice.sheet, Ice.softInk)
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
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .strokeBorder(Ice.softInk.opacity(0.7), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            .overlay(Text("\(index + 1)").font(.system(size: 13)).softText())
            .frame(width: 56, height: 56)
            .accessibilityHidden(true)
    }
}

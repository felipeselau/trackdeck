import TrackdeckCore
import SwiftUI

struct PadEditor: View {
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    @Binding var zone: PadZone?
    @FocusState private var isFocused: Bool
    @State private var trial: [PadPoint] = []
    @State private var preview: PadLive?

    var body: some View {
        GeometryReader { proxy in
            let geometry = PadGeometry(size: proxy.size)
            let regions = geometry.regions(of: layout, showsOffZones: true)
            ZStack(alignment: .topLeading) {
                PadFace(layout: layout, live: shownLive, selection: zone, showsOffZones: true)
                ForEach(regions) { region in
                    PadZoneButton(region: region, layout: layout, isSelected: zone == region.zone) {
                        choose(region.zone)
                    }
                    .modifier(ButtonDragging(zone: region.zone, isOn: region.isOn, move: move))
                    .placed(region.rect)
                }
                if zone == .canvas, layout.isCanvasEnabled, let canvas = regions.first(where: { $0.zone == .canvas }) {
                    Color.clear
                        .contentShape(Rectangle())
                        .placed(canvas.rect)
                        .gesture(drawing(geometry))
                        .accessibilityHidden(true)
                }
            }
            .overlay { focusRing(proxy.size.width * ZoneMap.sliderWidth / 2) }
        }
        .coordinateSpace(name: "pad")
        .focusable()
        .focusEffectDisabled()
        .focused($isFocused)
        .onMoveCommand(perform: step)
        .onChange(of: zone) { preview = nil }
        .onChange(of: layout) { preview = nil }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L("Your trackpad"))
    }

    private var shownLive: PadLive? {
        if session.live.isActive || session.live.outcome != nil {
            return session.live.layout.id == layout.id && session.live.source == .trackpad ? session.live : nil
        }
        return preview
    }

    @ViewBuilder
    private func focusRing(_ corner: CGFloat) -> some View {
        if isFocused {
            RoundedRectangle(cornerRadius: corner + 5, style: .continuous)
                .strokeBorder(Color(nsColor: .keyboardFocusIndicatorColor), lineWidth: 3)
                .padding(-5)
                .allowsHitTesting(false)
        }
    }

    private func choose(_ next: PadZone) {
        zone = next
        if case .button(let index) = next, index >= layout.buttons.count { _ = model.addButton(in: layout.id) }
    }

    private func move(_ source: Int, _ target: Int) {
        guard source != target else { return }
        model.moveButton(source, to: target, in: layout.id)
        zone = .button(target)
    }

    private func step(_ direction: MoveCommandDirection) {
        let count = max(1, layout.buttons.count)
        switch (zone, direction) {
        case (.button(let index), .left): zone = index > 0 ? .button(index - 1) : .slider(.left)
        case (.button(let index), .right): zone = index + 1 < count ? .button(index + 1) : .slider(.right)
        case (.button, .down), (.slider(.left), .right), (.slider(.right), .left), (.slider(.bottom), .up): zone = .canvas
        case (.canvas, .up), (.slider(.left), .up): zone = .button(0)
        case (.slider(.right), .up): zone = .button(count - 1)
        case (.canvas, .left): zone = .slider(.left)
        case (.canvas, .right): zone = .slider(.right)
        case (.canvas, .down), (.slider(.left), .down), (.slider(.right), .down): zone = .slider(.bottom)
        case (.slider(.bottom), .left): zone = .slider(.left)
        case (.slider(.bottom), .right): zone = .slider(.right)
        case (nil, _): zone = .button(0)
        default: break
        }
    }

    private func drawing(_ geometry: PadGeometry) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named("pad"))
            .onChanged { value in
                if trial.isEmpty { preview = PadLive(layout: layout) }
                trial.append(geometry.padPoint(value.location))
                preview?.zone = .canvas
                preview?.surface = session.live.surface
                preview?.stroke = trial
            }
            .onEnded { _ in
                let stroke = Stroke(points: trial)
                trial = []
                preview?.read(stroke, with: StrokeRecognizer(shapes: layout.shapes, surface: session.live.surface))
            }
    }
}

extension PadLive {
    func read(_ drawn: Stroke, with recognizer: StrokeRecognizer) {
        switch recognizer.recognize(drawn) {
        case .match(let id, _): outcome = layout.shapes.first { $0.id == id }.map(PadOutcome.matched)
        case .ambiguous: outcome = .ambiguous
        case .none: outcome = .unrecognised
        }
        zone = nil
    }
}

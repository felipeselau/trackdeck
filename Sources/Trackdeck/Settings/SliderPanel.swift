import TrackdeckCore
import SwiftUI

struct SliderPanel: View {
    let edge: PadEdge
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    @State private var editsUp = true
    @State private var showsList = false

    private enum Choice: Hashable { case off, function(SliderFunction), custom }

    private var function: SliderFunction? { layout.slider(on: edge) }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            PanelTitle(title: edge.title, detail: edge == .bottom
                ? L("Slide a finger left or right along the bottom.")
                : L("Slide a finger up or down along this edge."))
                .padding(.horizontal, 16)
            if !showsList, case .custom(let up, let down) = function {
                custom(up, down)
            } else {
                functions
            }
        }
        .padding(.top, 14)
    }

    private var functions: some View {
        List(selection: selection) {
            row(.off, "circle.dashed", L("Off, keep it as trackpad"))
            ForEach(SliderFunction.builtIns, id: \.self) { row(.function($0), $0.symbol, $0.title) }
            row(.custom, blank.symbol, blank.title)
        }
        .panelList()
    }

    private func row(_ choice: Choice, _ symbol: String, _ title: String) -> some View {
        PickerRow(symbol: symbol, title: title, isSelected: choice == current)
            .tag(choice)
    }

    private var blank: SliderFunction { .custom(up: .system(.nextTab), down: .system(.previousTab)) }

    private var current: Choice { function.map { $0.isCustom ? .custom : .function($0) } ?? .off }

    private var selection: Binding<Choice?> {
        Binding { current == .custom ? nil : current } set: { choice in
            guard let choice else { return }
            showsList = false
            guard choice != current else { return }
            switch choice {
            case .off: model.setSlider(nil, on: edge, in: layout.id)
            case .function(let next): model.setSlider(next, on: edge, in: layout.id)
            case .custom: model.setSlider(blank, on: edge, in: layout.id)
            }
        }
    }

    private func custom(_ up: PadAction, _ down: PadAction) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L("Direction"), selection: $editsUp) {
                Text(edge == .bottom ? L("To the right") : L("Upwards")).tag(true)
                Text(edge == .bottom ? L("To the left") : L("Downwards")).tag(false)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 16)
            picker(up, down, isUp: editsUp).id(editsUp)
            Button(L("Choose a Ready-Made Slider")) { showsList = true }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
        }
    }

    private func picker(_ up: PadAction, _ down: PadAction, isUp: Bool) -> some View {
        ActionPicker(action: isUp ? up : down, session: session) { next in
            model.replaceSlider(
                .custom(up: up, down: down), with: isUp ? .custom(up: next, down: down) : .custom(up: up, down: next),
                on: edge, in: layout.id
            )
        }
    }
}

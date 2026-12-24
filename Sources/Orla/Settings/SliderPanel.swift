import OrlaCore
import SwiftUI

struct SliderPanel: View {
    let edge: PadEdge
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    @State private var editsUp = true
    @State private var showsList = false

    private var function: SliderFunction? { layout.slider(on: edge) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: edge.title, detail: edge == .bottom
                ? L("Slide a finger left or right along the bottom.")
                : L("Slide a finger up or down along this edge."))
            if !showsList, case .custom(let up, let down) = function {
                custom(up, down)
            } else {
                functions
            }
        }
        .belowTitleBar(20)
    }

    private var functions: some View {
        ScrollView {
            VStack(spacing: 2) {
                option(nil)
                ForEach(SliderFunction.builtIns, id: \.self) { option($0) }
                option(.custom(up: .system(.nextTab), down: .system(.previousTab)))
            }
            .padding(6)
        }
        .sheetBox()
    }

    private func option(_ choice: SliderFunction?) -> some View {
        let isSelected = choice == function || (choice?.isCustom == true && function?.isCustom == true)
        return Button {
            showsList = false
            if !isSelected { model.setSlider(choice, on: edge, in: layout.id) }
        } label: {
            PickerRow(
                symbol: choice?.symbol ?? "circle.dashed",
                title: choice?.title ?? L("Off, keep it as trackpad"), isSelected: isSelected
            )
        }
        .buttonStyle(RowButtonStyle(isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func custom(_ up: PadAction, _ down: PadAction) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker(L("Direction"), selection: $editsUp) {
                Text(edge == .bottom ? L("To the right") : L("Upwards")).tag(true)
                Text(edge == .bottom ? L("To the left") : L("Downwards")).tag(false)
            }
            .pickerStyle(.segmented)
            .tint(Ice.control)
            .labelsHidden()
            picker(up, down, isUp: editsUp).id(editsUp)
            Button(L("Choose a Ready-Made Slider")) { showsList = true }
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

struct PickerRow: View {
    let symbol: String
    let title: String
    var isSelected = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).frame(width: 22)
            Text(title).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            if isSelected { Image(systemName: "checkmark").fontWeight(.semibold) }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 8)
        .frame(height: 28)
        .frame(maxWidth: .infinity)
    }
}

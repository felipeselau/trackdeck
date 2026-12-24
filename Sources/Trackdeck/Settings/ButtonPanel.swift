import TrackdeckCore
import SwiftUI

struct ButtonPanel: View {
    let index: Int
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                PanelTitle(
                    title: L("Button %d of %d", index + 1, layout.buttons.count),
                    detail: L("Rest a finger here, then lift.")
                )
                controls
            }
            .padding(.horizontal, 16)
            if layout.buttons.count > 1, layout.buttons.count <= 3 { width.padding(.horizontal, 16) }
            picker(layout.buttons[index])
        }
        .padding(.top, 14)
    }

    private func picker(_ button: PadButton) -> some View {
        ActionPicker(action: button.action, session: session) {
            model.replaceAction(button.action, with: $0, ofButton: button.id, in: layout.id)
        }
    }

    private var controls: some View {
        ControlGroup {
            Button { move(-1) } label: { Image(systemName: "arrow.left") }
                .disabled(index == 0)
                .help(L("Move left"))
                .accessibilityLabel(L("Move left"))
            Button { move(1) } label: { Image(systemName: "arrow.right") }
                .disabled(index == layout.buttons.count - 1)
                .help(L("Move right"))
                .accessibilityLabel(L("Move right"))
            Button { model.removeButton(index, in: layout.id) } label: { Image(systemName: "trash") }
                .help(L("Remove button"))
                .accessibilityLabel(L("Remove button"))
        }
        .fixedSize()
    }

    private var width: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("Width")).font(.callout).foregroundStyle(.secondary).accessibilityHidden(true)
            Picker(L("Width"), selection: weight) {
                Text(L("Normal")).tag(1.0)
                Text(L("Wide")).tag(2.0)
                Text(L("Widest")).tag(3.0)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
    }

    private var weight: Binding<Double> {
        Binding { min(3, max(1, layout.buttons[index].weight.rounded())) } set: {
            model.setButtonWeight($0, at: index, in: layout.id)
        }
    }

    private func move(_ offset: Int) {
        model.moveButton(index, to: index + offset, in: layout.id)
        navigation.zone = .button(index + offset)
    }
}

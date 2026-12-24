import OrlaCore
import SwiftUI

struct CanvasPanel: View {
    let layout: PadLayout
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(
                title: L("Shapes"),
                detail: layout.shapes.isEmpty || !layout.isCanvasEnabled
                    ? L("Draw a shape in the middle of the trackpad to run an action.")
                    : L("Draw on the pad at the left to try them. Nothing runs while you try.")
            )
            Toggle(L("Read shapes in this layout"), isOn: isEnabled)
                .toggleStyle(.switch)
                .tint(Ice.control)
                .controlSize(.small)
                .font(.system(size: 13))
            if layout.isCanvasEnabled {
                if layout.shapes.isEmpty { empty } else { list }
                Button { navigation.draft = ShapeDraft() } label: { Label(L("Teach a Shape"), systemImage: "scribble") }
                    .controlSize(.large)
                    .buttonStyle(.borderedProminent)
                    .tint(Ice.control)
            } else {
                Text(L("With shapes off, the middle stays an ordinary trackpad while you hold the key."))
                    .font(.system(size: 12)).softText()
                Spacer()
            }
        }
        .belowTitleBar(20)
    }

    private var isEnabled: Binding<Bool> {
        Binding { layout.isCanvasEnabled } set: { isOn in
            model.editLayout(layout.id, L("Change shapes")) { $0.isCanvasEnabled = isOn }
        }
    }

    private var empty: some View {
        VStack(spacing: 12) {
            TracingView(samples: Exemplar.loops, width: 2.5).frame(width: 96, height: 72)
            Text(L("You draw a shape three times and choose an action. After that, one stroke is enough."))
                .font(.system(size: 12)).softText().multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheetBox()
    }

    private var list: some View {
        ScrollView {
            VStack(spacing: 2) {
                ForEach(layout.shapes) { shape in
                    ShapeRow(shape: shape) {
                        navigation.draft = ShapeDraft(shape)
                    } delete: {
                        model.deleteShape(shape, in: layout.id)
                    }
                }
            }
            .padding(6)
        }
        .sheetBox()
    }
}

struct ShapeRow: View {
    let shape: ShapeBinding
    let edit: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button(action: edit) {
                HStack(spacing: 10) {
                    TracingView(samples: shape.samples).frame(width: 40, height: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(shape.name).font(.system(size: 13, weight: .medium)).lineLimit(1)
                        Text(shape.action.title).font(.system(size: 12)).softText().lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .padding(6)
            }
            .buttonStyle(RowButtonStyle())
            .accessibilityLabel(shape.name)
            .accessibilityValue(shape.action.title)
            .accessibilityHint(L("Opens the shape"))
            Button(action: delete) { Image(systemName: "trash").frame(width: 28, height: 28).contentShape(Rectangle()) }
                .buttonStyle(.plain)
                .softText()
                .help(L("Delete shape"))
                .accessibilityLabel(L("Delete %@", shape.name))
        }
        .contextMenu {
            Button(L("Edit"), action: edit)
            Button(L("Delete"), role: .destructive, action: delete)
        }
    }
}

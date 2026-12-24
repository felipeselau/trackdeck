import TrackdeckCore
import SwiftUI

struct CanvasPanel: View {
    let layout: PadLayout
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Group {
                PanelTitle(
                    title: L("Shapes"),
                    detail: layout.shapes.isEmpty || !layout.isCanvasEnabled
                        ? L("Draw a shape in the middle of the trackpad to run an action.")
                        : L("Draw on the pad at the left to try them. Nothing runs while you try.")
                )
                HStack {
                    Text(L("Read shapes in this layout")).accessibilityHidden(true)
                    Spacer()
                    Toggle(L("Read shapes in this layout"), isOn: isEnabled).toggleStyle(.switch).controlSize(.small).labelsHidden()
                }
            }
            .padding(.horizontal, 16)
            if layout.isCanvasEnabled {
                if layout.shapes.isEmpty { empty } else { list }
                Button { navigation.draft = ShapeDraft() } label: {
                    Label(L("Teach a Shape"), systemImage: "scribble").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            } else {
                Text(L("With shapes off, the middle stays an ordinary trackpad while you hold the key."))
                    .font(.callout).foregroundStyle(.secondary).padding(.horizontal, 16)
                Spacer()
            }
        }
        .padding(.top, 14)
    }

    private var isEnabled: Binding<Bool> {
        Binding { layout.isCanvasEnabled } set: { isOn in
            model.editLayout(layout.id, L("Change shapes")) { $0.isCanvasEnabled = isOn }
        }
    }

    private var empty: some View {
        VStack(spacing: 14) {
            TracingView(samples: Exemplar.loops, width: 3).frame(width: 108, height: 78)
            Text(L("You draw a shape three times and choose an action. After that, one stroke is enough."))
                .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        List {
            ForEach(layout.shapes) { shape in
                ShapeRow(shape: shape) {
                    navigation.draft = ShapeDraft(shape)
                } delete: {
                    model.deleteShape(shape, in: layout.id)
                }
            }
        }
        .panelList()
    }
}

struct ShapeRow: View {
    let shape: ShapeBinding
    let edit: () -> Void
    let delete: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            Button(action: edit) {
                HStack(spacing: 10) {
                    TracingView(samples: shape.samples).frame(width: 38, height: 38)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(shape.name).fontWeight(.medium).lineLimit(1)
                        Text(shape.action.title).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer(minLength: 4)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(shape.name)
            .accessibilityValue(shape.action.title)
            .accessibilityHint(L("Opens the shape"))
            Button(action: delete) { Image(systemName: "trash").frame(width: 26, height: 26).contentShape(Rectangle()) }
                .buttonStyle(.borderless)
                .help(L("Delete shape"))
                .accessibilityLabel(L("Delete %@", shape.name))
        }
        .contextMenu {
            Button(L("Edit"), action: edit)
            Button(L("Delete"), role: .destructive, action: delete)
        }
    }
}

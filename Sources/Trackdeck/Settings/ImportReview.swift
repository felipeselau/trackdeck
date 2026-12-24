import TrackdeckCore
import SwiftUI

struct ImportReview: View {
    let layout: PadLayout
    let model: SettingsModel
    let navigation: SettingsNavigation
    @State private var target: String?

    init(layout: PadLayout, model: SettingsModel, navigation: SettingsNavigation) {
        self.layout = layout
        self.model = model
        self.navigation = navigation
        _target = State(initialValue: layout.bundleID)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(
                title: L("Import “%@”?", layout.name),
                detail: actions.isEmpty
                    ? L("This layout only uses {app}’s built-in actions.")
                    : L("This layout can do the following on your Mac. Import it only if you trust where it came from.")
            )
            HStack(alignment: .top, spacing: 16) {
                PadFace(layout: layout, detail: .symbols)
                    .aspectRatio(PadSurface.builtIn.ratio, contentMode: .fit)
                    .padding(12)
                    .frame(width: 236)
                    .background { Backdrop() }
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .accessibilityHidden(true)
                if !actions.isEmpty { list }
            }
            Picker(L("Use it in"), selection: $target) {
                Text(L("Every app")).tag(String?.none)
                ForEach(choices, id: \.self) { id in
                    Text(AppInfo.name(for: id) ?? id).tag(String?.some(id))
                }
            }
            .fixedSize()
            if replaces { Note(text: L("This replaces the layout you have there now. You can undo."), kind: .warning) }
            Spacer(minLength: 0)
            HStack {
                Spacer()
                Button(L("Cancel"), role: .cancel) { navigation.sheet = nil }.keyboardShortcut(.cancelAction)
                Button(L("Import Layout")) {
                    let id = model.place(layout, for: target)
                    navigation.sheet = nil
                    navigation.open(id)
                }
            }
        }
        .padding(20)
        .frame(width: 580, height: 400)
    }

    private var actions: [PadAction] { layout.sensitiveActions }

    private var choices: [String] {
        let known = model.configuration.appLayouts.compactMap(\.bundleID)
        guard let own = layout.bundleID, !known.contains(own) else { return known }
        return [own] + known
    }

    private var replaces: Bool {
        target == nil || model.configuration.appLayouts.contains { $0.bundleID == target }
    }

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(actions.enumerated()), id: \.offset) { _, action in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: action.symbol).frame(width: 20)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(action.kindTitle).fontWeight(.medium)
                            Text(action.fullDescription).font(.callout).foregroundStyle(.secondary).textSelection(.enabled)
                        }
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

import OrlaCore
import SwiftUI

struct LayoutEditor: View {
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        if let draft = navigation.draft {
            TeachView(layout: layout, draft: draft, session: session, model: model, navigation: navigation)
        } else {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 20) {
                    LayoutHeader(layout: layout, model: model, navigation: navigation)
                    Spacer(minLength: 0)
                    PadEditor(layout: layout, session: session, model: model, zone: $navigation.zone)
                        .aspectRatio(session.live.surface.ratio, contentMode: .fit)
                        .frame(maxWidth: 720)
                        .frame(maxWidth: .infinity)
                    tryHint
                    Spacer(minLength: 0)
                }
                .belowTitleBar(24)
                Rectangle().fill(Ice.hairline).frame(width: 1)
                ZonePanel(layout: layout, session: session, model: model, navigation: navigation)
                    .frame(width: 300)
                    .background(Ice.panel)
            }
            .onAppear { session.mirrorsInWindow = true }
            .onDisappear { session.mirrorsInWindow = false }
            .onChange(of: layout.buttons.count) { keepZoneValid() }
            .onChange(of: layout.id) { keepZoneValid() }
        }
    }

    private var tryHint: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(L("Click a part to change it. Hold %@ to try it here.", model.preferences.activationKeys.title))
                .font(.system(size: 12))
                .softText()
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button {
                if let index = model.addButton(in: layout.id) { navigation.zone = .button(index) }
            } label: {
                Label(L("Add Button"), systemImage: "plus")
            }
            .disabled(layout.buttons.count >= PadLayout.maximumButtons)
            .help(L("Up to 8 buttons"))
            .fixedSize()
        }
    }

    private func keepZoneValid() {
        guard case .button(let index) = navigation.zone, index >= layout.buttons.count else { return }
        navigation.zone = .button(max(0, layout.buttons.count - 1))
    }
}

struct LayoutHeader: View {
    let layout: PadLayout
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        HStack(spacing: 12) {
            LayoutIcon(bundleID: layout.bundleID, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                if model.isBase(layout.id) {
                    Text(L("Every app")).font(.system(size: 20, weight: .semibold)).accessibilityAddTraits(.isHeader)
                } else {
                    CommittedField(text: layout.name, prompt: L("Layout name")) { model.rename(layout.id, to: $0) }
                        .font(.system(size: 20, weight: .semibold))
                        .textFieldStyle(.plain)
                        .id(layout.id)
                }
                Text(explanation).font(.system(size: 12)).softText().lineLimit(2)
            }
            Spacer(minLength: 12)
            Menu {
                LayoutActions(layout: layout, model: model, navigation: navigation)
            } label: {
                Label(L("Layout"), systemImage: "ellipsis.circle")
            }
            .fixedSize()
        }
    }

    private var explanation: String {
        guard let bundleID = layout.bundleID else { return L("Used in every app that has no layout of its own") }
        return L("Used when %@ is in front", AppInfo.name(for: bundleID) ?? bundleID)
    }
}

struct CommittedField: View {
    let text: String
    let prompt: String
    let commit: (String) -> Void
    @State private var value = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $value)
            .focused($isFocused)
            .onAppear { value = text }
            .onChange(of: text) { value = text }
            .onChange(of: isFocused) { if !isFocused { finish() } }
            .onSubmit(finish)
            .onDisappear(perform: finish)
    }

    private func finish() {
        guard value != text else { return }
        commit(value)
    }
}

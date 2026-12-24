import TrackdeckCore
import SwiftUI

struct Sidebar: View {
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        List(selection: place) {
            Section(L("Layouts")) {
                ForEach([model.configuration.base] + model.configuration.appLayouts) { row($0) }
            }
            Section(AppIdentity.name) {
                Label { Text(L("Mouse")) } icon: { Image(systemName: "computermouse") }.tag(SettingsNavigation.Place.mouse)
                Label { Text(L("General")) } icon: { Image(systemName: "gearshape") }.tag(SettingsNavigation.Place.general)
            }
        }
        .listStyle(.sidebar)
        .onDeleteCommand(perform: deleteSelected)
        .safeAreaInset(edge: .bottom) {
            Button { navigation.sheet = .addLayout(source: nil) } label: {
                Label(L("Add Layout…"), systemImage: "plus.circle").contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var place: Binding<SettingsNavigation.Place?> {
        Binding { navigation.place } set: { next in
            switch next {
            case .layout(let id): navigation.open(id)
            case .general, .mouse:
                navigation.draft = nil
                navigation.place = next ?? .general
            case nil: break
            }
        }
    }

    private func row(_ layout: PadLayout) -> some View {
        Label {
            if navigation.renaming == layout.id {
                CommittedField(
                    text: layout.displayName, prompt: L("Layout name"), commit: { model.rename(layout.id, to: $0) },
                    end: { navigation.renaming = nil }, takesFocus: true
                )
            } else {
                Text(layout.displayName).lineLimit(1)
            }
        } icon: {
            LayoutIcon(bundleID: layout.bundleID, size: 18)
        }
        .tag(SettingsNavigation.Place.layout(layout.id))
        .contextMenu { LayoutActions(layout: layout, model: model, navigation: navigation) }
    }

    private func deleteSelected() {
        if case .layout(let id) = navigation.place { model.deleteLayout(id) }
    }
}

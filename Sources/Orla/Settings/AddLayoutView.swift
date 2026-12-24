import AppKit
import OrlaCore
import SwiftUI
import UniformTypeIdentifiers

struct AddLayoutView: View {
    let source: PadLayout?
    let model: SettingsModel
    let navigation: SettingsNavigation
    @State private var apps: [AppInfo]
    @State private var chosen: AppInfo?
    @State private var start: Start

    enum Start: Hashable { case source, base, empty, template(String) }

    init(source: PadLayout?, model: SettingsModel, navigation: SettingsNavigation, apps: [AppInfo]? = nil) {
        self.source = source
        self.model = model
        self.navigation = navigation
        _apps = State(initialValue: apps ?? AppInfo.running())
        _start = State(initialValue: source == nil ? .base : .source)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(
                title: source == nil ? L("Add a layout for an app") : L("Duplicate for another app"),
                detail: L("The pad switches to this layout whenever that app is in front.")
            )
            appList
            HStack {
                Button(L("Choose Another App…"), action: browse)
                Spacer()
                Picker(L("Start from"), selection: $start) { options }.fixedSize()
            }
            if let chosen, existing(chosen) {
                Note(text: L("%@ already has a layout. This one will replace it. You can undo.", chosen.name), kind: .warning)
            }
            HStack {
                Spacer()
                Button(L("Cancel"), role: .cancel) { navigation.sheet = nil }.keyboardShortcut(.cancelAction)
                Button(L("Add Layout"), action: add).keyboardShortcut(.defaultAction).tint(Ice.control).disabled(chosen == nil)
            }
        }
        .padding(20)
        .frame(width: 520, height: 480)
        .onChange(of: chosen) { suggestTemplate() }
    }

    private var appList: some View {
        ScrollView {
            VStack(spacing: 2) {
                ForEach(apps) { app in
                    Button { chosen = app } label: {
                        HStack(spacing: 10) {
                            LayoutIcon(bundleID: app.bundleID, size: 24)
                            Text(app.name).font(.system(size: 13)).lineLimit(1)
                            Spacer()
                            if existing(app) {
                                Text(L("Has a layout")).font(.system(size: 12)).opacity(0.8)
                            }
                        }
                        .padding(.horizontal, 8)
                        .frame(height: 34)
                    }
                    .buttonStyle(RowButtonStyle(isSelected: chosen == app))
                    .accessibilityAddTraits(chosen == app ? .isSelected : [])
                }
                if apps.isEmpty {
                    Text(L("No other apps are open. Choose one from your Applications folder."))
                        .font(.system(size: 13)).softText().padding(24)
                }
            }
            .padding(6)
            .frame(maxWidth: .infinity)
        }
        .sheetBox()
    }

    @ViewBuilder
    private var options: some View {
        if let source { Text(L("Copy of %@", source.displayName)).tag(Start.source) }
        Text(L("Copy of Every app")).tag(Start.base)
        Text(L("Empty pad")).tag(Start.empty)
        Divider()
        ForEach(PadTemplate.all) { Text(L($0.name)).tag(Start.template($0.id)) }
    }

    private func existing(_ app: AppInfo) -> Bool {
        model.configuration.appLayouts.contains { $0.bundleID == app.bundleID }
    }

    private func suggestTemplate() {
        guard source == nil, let chosen else { return }
        let match = PadTemplate.all.first { $0.bundleIDs.contains(chosen.bundleID) }
        start = match.map { .template($0.id) } ?? .base
    }

    private func browse() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url, let app = AppInfo.at(url) else { return }
        if !apps.contains(where: { $0.bundleID == app.bundleID }) { apps.insert(app, at: 0) }
        chosen = apps.first { $0.bundleID == app.bundleID }
    }

    private func add() {
        guard let chosen else { return }
        var layout = content(for: chosen)
        layout.name = chosen.name
        let id = model.place(layout, for: chosen.bundleID)
        navigation.sheet = nil
        navigation.open(id)
    }

    private func content(for app: AppInfo) -> PadLayout {
        switch start {
        case .source: source ?? model.configuration.base
        case .base: model.configuration.base
        case .empty: PadLayout(name: app.name)
        case .template(let id):
            PadTemplate.all.first { $0.id == id }?.instantiate(bundleID: app.bundleID) ?? model.configuration.base
        }
    }
}

import TrackdeckCore
import SwiftUI

struct SettingsRoot: View {
    let session: PadSession
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        NavigationSplitView {
            Sidebar(model: model, navigation: navigation).navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
        } detail: {
            detail
        }
        .environment(model)
        .sheet(item: $navigation.sheet) { sheet in
            SettingsSheet(sheet: sheet, model: model, navigation: navigation)
        }
        .alert(L("That did not work"), isPresented: hasProblem) {
            Button(L("OK")) { navigation.problem = nil }
        } message: {
            Text(navigation.problem ?? "")
        }
        .onAppear(perform: track)
        .onChange(of: navigation.place) { track() }
    }

    @ViewBuilder
    private var detail: some View {
        switch navigation.place {
        case .general:
            GeneralView(session: session, model: model)
                .safeAreaInset(edge: .top, spacing: 0) { StatusBanner(session: session, model: model) }
                .overlay(alignment: .bottom) { RemovalBar(model: model) }
                .columnHeight()
                .navigationTitle(L("General"))
                .navigationSubtitle("")
        case .mouse:
            MouseEditor(session: session, model: model, navigation: navigation)
        case .layout(let id):
            if let layout = model.layout(id) {
                LayoutEditor(layout: layout, session: session, model: model, navigation: navigation)
            } else {
                Color.clear.onAppear { navigation.open(model.configuration.base.id) }
            }
        }
    }

    private var hasProblem: Binding<Bool> {
        Binding { navigation.problem != nil } set: { if !$0 { navigation.problem = nil } }
    }

    private func track() {
        if case .layout(let id) = navigation.place { session.previewLayoutID = id } else { session.previewLayoutID = nil }
    }
}

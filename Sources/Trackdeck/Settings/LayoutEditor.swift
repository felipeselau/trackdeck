import TrackdeckCore
import SwiftUI

struct LayoutEditor: View {
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        stage
            .safeAreaInset(edge: .top, spacing: 0) { StatusBanner(session: session, model: model) }
            .overlay(alignment: .bottom) { RemovalBar(model: model) }
            .columnHeight()
            .background { Backdrop().continuesUnderSidebars().ignoresSafeArea() }
            .toolbar { tools }
            .inspector(isPresented: $navigation.showsInspector) {
                panel.columnHeight().inspectorColumnWidth(min: 270, ideal: 290, max: 360).toolbar { inspectorToggle }
            }
            .navigationTitle(title)
            .navigationSubtitle(navigation.draft == nil ? explanation : layout.displayName)
            .onAppear { session.mirrorsInWindow = true }
            .onDisappear { session.mirrorsInWindow = false }
            .onChange(of: layout.buttons.count) { keepZoneValid() }
            .onChange(of: layout.id) { keepZoneValid() }
    }

    @ViewBuilder
    private var stage: some View {
        if let draft = navigation.draft {
            TeachView(draft: draft, session: session, model: model)
        } else {
            VStack(spacing: 18) {
                Spacer(minLength: 0)
                PadEditor(layout: layout, session: session, model: model, zone: $navigation.zone)
                    .aspectRatio(session.live.surface.ratio, contentMode: .fit)
                    .frame(maxWidth: 760)
                Text(L("Click a part to change it. Hold %@ to try it here.", model.preferences.activationKeys.title))
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(24)
        }
    }

    @ViewBuilder
    private var panel: some View {
        if let draft = navigation.draft {
            TeachForm(layout: layout, draft: draft, session: session, model: model, navigation: navigation)
        } else {
            ZonePanel(layout: layout, session: session, model: model, navigation: navigation)
        }
    }

    @ToolbarContentBuilder
    private var tools: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            if navigation.draft == nil {
                Button {
                    if let index = model.addButton(in: layout.id) { navigation.zone = .button(index) }
                } label: {
                    Label(L("Add Button"), systemImage: "plus")
                }
                .disabled(layout.buttons.count >= PadLayout.maximumButtons)
                .help("\(L("Add Button")). \(L("Up to 8 buttons"))")
                Menu {
                    LayoutActions(layout: layout, model: model, navigation: navigation)
                } label: {
                    Label(L("Layout"), systemImage: "ellipsis")
                }
                .help(L("Layout"))
            }
        }
    }

    @ToolbarContentBuilder
    private var inspectorToggle: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button { navigation.showsInspector.toggle() } label: {
                Label(L("Show or hide the choices"), systemImage: "sidebar.trailing")
            }
            .help(L("Show or hide the choices"))
        }
    }

    private var title: String {
        guard let draft = navigation.draft else { return layout.displayName }
        return draft.isNew ? L("Teach a shape") : L("Edit shape")
    }

    private var explanation: String {
        guard let bundleID = layout.bundleID else { return L("Used in every app that has no layout of its own") }
        return L("Used when %@ is in front", AppInfo.name(for: bundleID) ?? bundleID)
    }

    private func keepZoneValid() {
        guard case .button(let index) = navigation.zone, index >= layout.buttons.count else { return }
        navigation.zone = .button(max(0, layout.buttons.count - 1))
    }
}

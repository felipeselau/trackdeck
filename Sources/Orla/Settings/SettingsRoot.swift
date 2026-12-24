import OrlaCore
import SwiftUI

struct SettingsRoot: View {
    let session: PadSession
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        HStack(spacing: 0) {
            Sidebar(session: session, model: model, navigation: navigation)
                .frame(width: 212)
            Rectangle().fill(Ice.hairline).frame(width: 1)
            VStack(spacing: 0) {
                StatusBanner(session: session, model: model)
                detail
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Ice.ground)
        .environment(model)
        .foregroundStyle(Ice.ink)
        .overlay(alignment: .bottom) { RemovalBar(model: model).padding(.bottom, 16) }
        .sheet(item: $navigation.sheet) { sheet in
            SettingsSheet(sheet: sheet, session: session, model: model, navigation: navigation)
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

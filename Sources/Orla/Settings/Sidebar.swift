import OrlaCore
import SwiftUI

struct Sidebar: View {
    let session: PadSession
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Layouts"))
                        .font(.system(size: 12, weight: .semibold))
                        .softText()
                        .padding(.leading, 8)
                        .padding(.bottom, 4)
                        .accessibilityAddTraits(.isHeader)
                    ForEach([model.configuration.base] + model.configuration.appLayouts) { row($0) }
                }
                .padding(10)
            }
            .focusable()
            .onMoveCommand(perform: step)
            .onDeleteCommand(perform: deleteSelected)
            .padding(.top, 36)

            VStack(alignment: .leading, spacing: 2) {
                footerButton(L("Add Layout…"), "plus") { navigation.sheet = .addLayout(source: nil) }
                footerButton(L("General"), "gearshape", isSelected: navigation.place == .general) {
                    navigation.draft = nil
                    navigation.place = .general
                }
            }
            .padding(10)
        }
        .background(Ice.sidebar)
    }

    private func row(_ layout: PadLayout) -> some View {
        let isSelected = navigation.place == .layout(layout.id)
        return Button { navigation.open(layout.id) } label: {
            HStack(spacing: 8) {
                LayoutIcon(bundleID: layout.bundleID)
                Text(layout.displayName).font(.system(size: 13)).lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(height: 30)
        }
        .buttonStyle(RowButtonStyle(isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .contextMenu { LayoutActions(layout: layout, model: model, navigation: navigation) }
    }

    private func step(_ direction: MoveCommandDirection) {
        let ids = [model.configuration.base.id] + model.configuration.appLayouts.map(\.id)
        guard case .layout(let id) = navigation.place, let index = ids.firstIndex(of: id) else { return }
        if direction == .up, index > 0 { navigation.open(ids[index - 1]) }
        if direction == .down, index + 1 < ids.count { navigation.open(ids[index + 1]) }
    }

    private func footerButton(
        _ title: String, _ symbol: String, isSelected: Bool = false, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol).frame(width: 20)
                Text(title).lineLimit(1)
                Spacer(minLength: 0)
            }
            .font(.system(size: 13))
            .padding(.horizontal, 8)
            .frame(height: 30)
        }
        .buttonStyle(RowButtonStyle(isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func deleteSelected() {
        if case .layout(let id) = navigation.place { model.deleteLayout(id) }
    }
}

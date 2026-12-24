import TrackdeckCore
import SwiftUI

struct ActionPicker: View {
    let action: PadAction
    let session: PadSession
    let choose: (PadAction) -> Void
    @State private var query = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if ActionKind(action) != nil {
                ActionDetailEditor(action: action, session: session, choose: choose).padding(.horizontal, 16)
            }
            SearchField(prompt: L("Search actions"), text: $query).padding(.horizontal, 16)
            results
        }
    }

    @ViewBuilder
    private var results: some View {
        let groups = ActionGroup.matching(query)
        if groups.isEmpty {
            VStack(spacing: 6) {
                Text(L("No action called “%@”", query)).font(.headline)
                Text(L("Clear the search and pick “Keyboard shortcut” to use one the app already has."))
                    .font(.callout).foregroundStyle(.secondary)
                Button(L("Clear search")) { query = "" }.padding(.top, 6)
            }
            .multilineTextAlignment(.center)
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            ScrollViewReader { scroller in
                List(selection: selection(groups)) {
                    ForEach(groups) { group in
                        Section(group.title) {
                            ForEach(group.entries) { entry in
                                PickerRow(symbol: entry.action.symbol, title: entry.title, isSelected: isSelected(entry)).id(entry.id)
                            }
                        }
                    }
                }
                .panelList()
                .onAppear {
                    if let current = groups.flatMap(\.entries).first(where: isSelected) { scroller.scrollTo(current.id, anchor: .center) }
                }
            }
        }
    }

    private func selection(_ groups: [ActionGroup]) -> Binding<PadAction?> {
        Binding { groups.flatMap(\.entries).first(where: isSelected)?.id } set: { next in
            guard let next, let entry = groups.flatMap(\.entries).first(where: { $0.id == next }), !isSelected(entry) else { return }
            choose(next)
        }
    }

    private func isSelected(_ entry: ActionEntry) -> Bool {
        if let kind = ActionKind(action) { return ActionKind(entry.action) == kind }
        return entry.action == action
    }
}

struct PickerRow: View {
    let symbol: String
    let title: String
    var isSelected = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).frame(width: 22)
            Text(title).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            if isSelected { Image(systemName: "checkmark").fontWeight(.semibold).accessibilityHidden(true) }
        }
    }
}

extension View {
    func columnHeight() -> some View {
        frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .top)
    }

    func panelList() -> some View { listStyle(.inset).scrollContentBackground(.hidden) }
}

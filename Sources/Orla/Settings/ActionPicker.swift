import OrlaCore
import SwiftUI

struct ActionPicker: View {
    let action: PadAction
    let session: PadSession
    let choose: (PadAction) -> Void
    @State private var query = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if ActionKind(action) != nil {
                ActionDetailEditor(action: action, session: session, choose: choose)
            }
            VStack(spacing: 0) {
                search
                Rectangle().fill(Ice.hairline).frame(height: 1)
                results
            }
            .sheetBox()
        }
    }

    private var search: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").softText()
            TextField(L("Search actions"), text: $query, prompt: Text(verbatim: ""))
                .icePrompt(L("Search actions"), isShown: query.isEmpty).textFieldStyle(.plain)
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
                    .softText()
                    .accessibilityLabel(L("Clear search"))
            }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 12)
        .frame(height: 34)
    }

    @ViewBuilder
    private var results: some View {
        let groups = ActionGroup.matching(query)
        if groups.isEmpty {
            VStack(spacing: 4) {
                Text(L("No action called “%@”", query)).font(.system(size: 13, weight: .medium)).multilineTextAlignment(.center)
                Text(L("Clear the search and pick “Keyboard shortcut” to use one the app already has."))
                    .font(.system(size: 12)).softText().multilineTextAlignment(.center)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        } else {
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(groups) { group in
                            Text(group.title)
                                .font(.system(size: 11, weight: .semibold))
                                .softText()
                                .padding(.horizontal, 8)
                                .padding(.top, group.id == groups.first?.id ? 4 : 12)
                                .padding(.bottom, 2)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(group.entries) { entry in row(entry) }
                        }
                    }
                    .padding(6)
                }
                .onAppear {
                    if let current = groups.flatMap(\.entries).first(where: isSelected) { scroller.scrollTo(current.id, anchor: .center) }
                }
            }
        }
    }

    private func row(_ entry: ActionEntry) -> some View {
        let isSelected = isSelected(entry)
        return Button {
            if !isSelected { choose(entry.action) }
        } label: {
            PickerRow(symbol: entry.action.symbol, title: entry.title, isSelected: isSelected)
        }
        .buttonStyle(RowButtonStyle(isSelected: isSelected))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .id(entry.id)
    }

    private func isSelected(_ entry: ActionEntry) -> Bool {
        if let kind = ActionKind(action) { return ActionKind(entry.action) == kind }
        return entry.action == action
    }
}

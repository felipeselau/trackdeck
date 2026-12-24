import Foundation
import TrackdeckCore

enum ActionKind: CaseIterable {
    case keystroke, text, file, link, shortcut

    init?(_ action: PadAction) {
        switch action {
        case .none, .system: return nil
        case .keystroke: self = .keystroke
        case .typeText: self = .text
        case .openFile: self = .file
        case .openLink: self = .link
        case .runShortcut: self = .shortcut
        }
    }

    var blank: PadAction {
        switch self {
        case .keystroke: .keystroke(KeyCombo(keyCode: 0, modifiers: [], label: ""))
        case .text: .typeText("")
        case .file: .openFile(path: "")
        case .link: .openLink("")
        case .shortcut: .runShortcut(name: "")
        }
    }
}

struct ActionEntry: Identifiable {
    let action: PadAction
    let title: String
    var id: PadAction { action }
}

struct ActionGroup: Identifiable {
    let id: String
    let title: String
    let entries: [ActionEntry]

    @MainActor
    static func matching(_ query: String) -> [ActionGroup] {
        let needle = query.trimmingCharacters(in: .whitespaces)
        return all().compactMap { group in
            guard !needle.isEmpty else { return group }
            let entries = group.entries.filter { $0.title.localizedStandardContains(needle) }
            return entries.isEmpty ? nil : ActionGroup(id: group.id, title: group.title, entries: entries)
        }
    }

    @MainActor
    private static func all() -> [ActionGroup] {
        let own = [ActionEntry(action: .none, title: PadAction.none.title)]
            + ActionKind.allCases.map { ActionEntry(action: $0.blank, title: $0.blank.kindTitle) }
        let system = ActionCategory.allCases.map { category in
            ActionGroup(
                id: category.rawValue, title: category.title,
                entries: SystemAction.allCases.filter { $0.category == category }
                    .map { ActionEntry(action: .system($0), title: $0.title) }
            )
        }
        return [ActionGroup(id: "own", title: L("Your own"), entries: own)] + system.filter { !$0.entries.isEmpty }
    }
}

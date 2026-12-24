import AppKit
import OrlaCore
import SwiftUI

struct ActionDetailEditor: View {
    let action: PadAction
    let session: PadSession
    let choose: (PadAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(action.kindTitle)
            editor
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .sheetBox()
    }

    @ViewBuilder
    private var editor: some View {
        switch action {
        case .none, .system: EmptyView()
        case .keystroke(let combo):
            ShortcutRecorder(combo: combo, session: session) { choose(.keystroke($0)) }
        case .typeText(let text):
            CommittedField(text: text, prompt: L("Text to type")) { choose(.typeText($0)) }.textFieldStyle(.roundedBorder)
        case .openFile(let path):
            file(path)
        case .openLink(let link):
            CommittedField(text: link, prompt: "https://") { choose(.openLink($0.withScheme)) }.textFieldStyle(.roundedBorder)
            if !link.isEmpty, URL(string: link)?.scheme == nil {
                Note(text: L("This link does not look complete."), kind: .problem)
            }
        case .runShortcut(let name):
            CommittedField(text: name, prompt: L("Name in the Shortcuts app")) { choose(.runShortcut(name: $0)) }
                .textFieldStyle(.roundedBorder)
            Note(text: L("Write the name exactly as it appears in Shortcuts."))
        }
    }

    @ViewBuilder
    private func file(_ path: String) -> some View {
        if !path.isEmpty {
            HStack(spacing: 8) {
                Image(nsImage: NSWorkspace.shared.icon(forFile: path)).resizable().frame(width: 20, height: 20)
                Text(FileManager.default.displayName(atPath: path)).font(.system(size: 13)).lineLimit(1)
            }
            if !FileManager.default.fileExists(atPath: path) {
                Note(text: L("This file is no longer there. Choose it again."), kind: .problem)
            }
        }
        Button(L("Choose…")) {
            let panel = NSOpenPanel()
            panel.canChooseDirectories = true
            panel.directoryURL = URL(fileURLWithPath: "/Applications")
            if panel.runModal() == .OK, let url = panel.url { choose(.openFile(path: url.path)) }
        }
    }
}

private extension String {
    var withScheme: String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, URL(string: trimmed)?.scheme == nil else { return trimmed }
        return "https://" + trimmed
    }
}

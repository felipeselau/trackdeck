import SwiftUI

struct CommittedField: View {
    let text: String
    let prompt: String
    let commit: (String) -> Void
    @Environment(SettingsModel.self) private var model: SettingsModel?
    @State private var value = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $value, prompt: Text(verbatim: ""))
            .icePrompt(prompt, isShown: value.isEmpty)
            .focused($isFocused)
            .onAppear { value = text }
            .onChange(of: text) { value = text }
            .onChange(of: value) { holdForQuit() }
            .onChange(of: isFocused) { if !isFocused { finish() } }
            .onSubmit(finish)
            .onDisappear(perform: finish)
    }

    private func holdForQuit() {
        let commit = commit
        let value = value
        model?.pendingEdit = value == text ? nil : { commit(value) }
    }

    private func finish() {
        guard value != text else { return }
        model?.pendingEdit = nil
        commit(value)
    }
}

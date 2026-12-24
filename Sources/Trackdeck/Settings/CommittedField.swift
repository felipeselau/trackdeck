import SwiftUI

struct CommittedField: View {
    let text: String
    let prompt: String
    let commit: (String) -> Void
    var end: () -> Void = {}
    var takesFocus = false
    @Environment(SettingsModel.self) private var model: SettingsModel?
    @State private var value = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(prompt, text: $value, prompt: Text(prompt))
            .focused($isFocused)
            .onAppear {
                value = text
                if takesFocus { DispatchQueue.main.async { isFocused = true } }
            }
            .onChange(of: text) { value = text }
            .onChange(of: value) { holdForQuit() }
            .onChange(of: isFocused) { if !isFocused { finish(); end() } }
            .onSubmit { finish(); end() }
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

import TrackdeckCore
import SwiftUI

struct GeneralView: View {
    let session: PadSession
    let model: SettingsModel
    @State private var login: LoginItem

    init(session: PadSession, model: SettingsModel) {
        self.session = session
        self.model = model
        _login = State(initialValue: LoginItem(isRehearsal: model.isRehearsal))
    }

    var body: some View {
        Form {
            Section(L("Key to hold")) { KeyChooser(session: session, model: model).padding(.vertical, 6) }
            Section(L("On-screen pad")) { indicator }
            Section(L("Feel")) { feel }
            Section(L("Mac")) { system }
        }
        .formStyle(.grouped)
        .onAppear { login.refresh() }
    }

    @ViewBuilder
    private var indicator: some View {
        HStack(spacing: 14) {
            ForEach([IndicatorStyle.fullPad, .minimal, .hidden], id: \.self) { style in
                IndicatorChoice(
                    style: style, layout: model.configuration.base,
                    isSelected: model.preferences.indicatorStyle == style
                ) { model.setPreferences { $0.indicatorStyle = style } }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        Picker(L("Where it appears"), selection: preference(\.indicatorPlacement)) {
            Text(L("Bottom of the screen")).tag(IndicatorPlacement.bottomOfScreen)
            Text(L("Beside the pointer")).tag(IndicatorPlacement.besidePointer)
        }
        .disabled(model.preferences.indicatorStyle == .hidden)
    }

    @ViewBuilder
    private var feel: some View {
        Slider(value: preference(\.sensitivity), in: 0.5 ... 2, step: 0.25) {
            Text(L("Slider sensitivity"))
        } minimumValueLabel: {
            Text(L("Slow")).font(.callout).foregroundStyle(.secondary)
        } maximumValueLabel: {
            Text(L("Fast")).font(.callout).foregroundStyle(.secondary)
        }
        Toggle(L("Tap my finger at each step"), isOn: preference(\.isHapticsEnabled))
    }

    @ViewBuilder
    private var system: some View {
        Toggle(L("Open {app} when I log in"), isOn: Binding { login.isOn } set: { login.set($0) })
        if let problem = login.problem { Note(text: problem, kind: .problem) }
        if login.needsApproval {
            HStack {
                Note(text: L("macOS is waiting for you to allow {app} in Login Items."), kind: .warning)
                Button(L("Open Login Items")) { login.openSettings() }.fixedSize()
            }
        }
        Note(text: L("{app} uses the language of your Mac. It never connects to the internet."))
    }

    private func preference<Value>(_ path: WritableKeyPath<Preferences, Value>) -> Binding<Value> {
        Binding { model.preferences[keyPath: path] } set: { value in
            model.setPreferences { $0[keyPath: path] = value }
        }
    }
}

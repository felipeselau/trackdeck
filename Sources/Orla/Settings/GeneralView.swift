import OrlaCore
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
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text(L("General")).font(.system(size: 20, weight: .semibold)).accessibilityAddTraits(.isHeader)
                group(L("Key to hold")) { KeyChooser(session: session, model: model) }
                group(L("On-screen pad")) { indicator }
                group(L("Feel")) { feel }
                group(L("Mac")) { system }
            }
            .tint(Ice.control)
            .belowTitleBar(24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear { login.refresh() }
    }

    private func group(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title)
            content()
        }
    }

    private var indicator: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ForEach([IndicatorStyle.fullPad, .minimal, .hidden], id: \.self) { style in
                    IndicatorChoice(
                        style: style, layout: model.configuration.base,
                        isSelected: model.preferences.indicatorStyle == style
                    ) { model.setPreferences { $0.indicatorStyle = style } }
                }
            }
            Picker(L("Where it appears"), selection: preference(\.indicatorPlacement)) {
                Text(L("Bottom of the screen")).tag(IndicatorPlacement.bottomOfScreen)
                Text(L("Beside the pointer")).tag(IndicatorPlacement.besidePointer)
            }
            .fixedSize()
            .disabled(model.preferences.indicatorStyle == .hidden)
        }
    }

    private var feel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Text(L("Slider sensitivity"))
                Slider(value: preference(\.sensitivity), in: 0.5 ... 2, step: 0.25) {
                    Text(L("Slider sensitivity"))
                } minimumValueLabel: {
                    Text(L("Slow")).font(.system(size: 12)).softText()
                } maximumValueLabel: {
                    Text(L("Fast")).font(.system(size: 12)).softText()
                }
                .labelsHidden()
                .frame(maxWidth: 320)
            }
            Toggle(L("Tap my finger at each step"), isOn: preference(\.isHapticsEnabled)).toggleStyle(IceCheckbox())
        }
        .font(.system(size: 13))
    }

    private var system: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(L("Open Orla when I log in"), isOn: Binding { login.isOn } set: { login.set($0) }).toggleStyle(IceCheckbox())
            if let problem = login.problem { Note(text: problem, kind: .problem) }
            if login.needsApproval {
                HStack {
                    Note(text: L("macOS is waiting for you to allow Orla in Login Items."), kind: .warning)
                    Button(L("Open Login Items")) { login.openSettings() }.fixedSize()
                }
            }
            Note(text: L("Orla uses the language of your Mac. It never connects to the internet."))
        }
        .font(.system(size: 13))
    }

    private func preference<Value>(_ path: WritableKeyPath<Preferences, Value>) -> Binding<Value> {
        Binding { model.preferences[keyPath: path] } set: { value in
            model.setPreferences { $0[keyPath: path] = value }
        }
    }
}

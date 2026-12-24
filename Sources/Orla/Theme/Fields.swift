import SwiftUI

struct IceCheckbox: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(spacing: 7) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(configuration.isOn ? Ice.control : Ice.sheet)
                    .strokeBorder(configuration.isOn ? Ice.control : Ice.softInk, lineWidth: 1.25)
                    .frame(width: 16, height: 16)
                    .overlay {
                        if configuration.isOn {
                            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
                        }
                    }
                configuration.label
            }
            .contentShape(Rectangle())
            .opacity(isEnabled ? 1 : 0.5)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }.toggleStyle(.checkbox)
        }
    }
}

struct IceField: ViewModifier {
    @FocusState private var isFocused: Bool

    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .focused($isFocused)
            .padding(.horizontal, 8)
            .frame(height: 28)
            .background(Ice.sheet, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(isFocused ? Ice.line : Ice.hairline, lineWidth: isFocused ? 2 : 1)
            }
    }
}

extension View {
    func iceField() -> some View { modifier(IceField()) }
}

extension TextField where Label == Text {
    func icePrompt(_ prompt: String, isShown: Bool) -> some View {
        overlay(alignment: .leading) {
            if isShown {
                Text(prompt)
                    .font(.system(size: 13))
                    .foregroundStyle(Ice.softInk)
                    .lineLimit(1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

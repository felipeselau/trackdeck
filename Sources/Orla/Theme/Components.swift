import SwiftUI

struct SheetBox: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Ice.sheet, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Ice.hairline))
    }
}

extension View {
    func sheetBox() -> some View { modifier(SheetBox()) }

    func belowTitleBar(_ inset: CGFloat) -> some View {
        padding([.horizontal, .bottom], inset).padding(.top, 36)
    }

    func softText() -> some View { foregroundStyle(Ice.softInk) }
}

struct SectionTitle: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(Ice.ink)
            .accessibilityAddTraits(.isHeader)
    }
}

struct Note: View {
    enum Kind { case plain, warning, problem }
    let text: String
    var kind = Kind.plain

    var body: some View {
        Label {
            Text(text).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
        }
        .font(.system(size: 12))
        .foregroundStyle(kind == .problem ? Ice.alert : Ice.softInk)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var symbol: String {
        switch kind {
        case .plain: "info.circle"
        case .warning: "exclamationmark.triangle"
        case .problem: "xmark.octagon"
        }
    }
}

struct RowButtonStyle: ButtonStyle {
    var isSelected = false
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isSelected ? Ice.onLine : Ice.ink)
            .background(fill(configuration.isPressed), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .onHover { isHovered = $0 }
    }

    private func fill(_ isPressed: Bool) -> Color {
        if isSelected { return Ice.line }
        if isPressed { return Ice.line.opacity(0.24) }
        return isHovered ? Ice.line.opacity(0.1) : .clear
    }
}

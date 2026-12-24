import OrlaCore
import SwiftUI

struct PadZoneButton: View {
    let region: PadRegion
    let layout: PadLayout
    let isSelected: Bool
    let action: () -> Void
    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Rectangle()
                .fill(isHovered && !isSelected ? Ice.line.opacity(0.1) : .clear)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help(help)
        .accessibilityLabel(name)
        .accessibilityValue(value)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var help: String { "\(name): \(value)" }

    private var name: String {
        switch region.zone {
        case .slider(let edge): edge.title
        case .button(let index): L("Button %d", index + 1)
        case .canvas: L("Shapes")
        }
    }

    private var value: String {
        switch region.zone {
        case .slider(let edge): layout.slider(on: edge)?.title ?? L("Off")
        case .button(let index):
            layout.buttons.indices.contains(index) ? layout.buttons[index].action.title : L("Add a button")
        case .canvas:
            layout.isCanvasEnabled ? L("%d taught", layout.shapes.count) : L("Off")
        }
    }
}

struct ButtonDragging: ViewModifier {
    let zone: PadZone
    let isOn: Bool
    let move: (Int, Int) -> Void

    func body(content: Content) -> some View {
        if case .button(let index) = zone, isOn {
            content
                .draggable("orla.button.\(index)")
                .dropDestination(for: String.self) { items, _ in
                    guard let text = items.first, text.hasPrefix("orla.button."),
                          let source = Int(text.dropFirst(12)) else { return false }
                    move(source, index)
                    return true
                }
        } else {
            content
        }
    }
}

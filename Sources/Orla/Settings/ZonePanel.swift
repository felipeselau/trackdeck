import OrlaCore
import SwiftUI

struct ZonePanel: View {
    let layout: PadLayout
    let session: PadSession
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        switch navigation.zone {
        case .slider(let edge):
            SliderPanel(edge: edge, layout: layout, session: session, model: model).id("\(layout.id)\(edge)")
        case .button(let index) where layout.buttons.indices.contains(index):
            ButtonPanel(index: index, layout: layout, session: session, model: model, navigation: navigation)
                .id(layout.buttons[index].id)
        case .button:
            EmptyPanel(
                title: L("No buttons yet"),
                text: L("Buttons sit along the top of the trackpad. Rest a finger on one and lift to use it."),
                action: L("Add Button")
            ) {
                if let index = model.addButton(in: layout.id) { navigation.zone = .button(index) }
            }
        case .canvas:
            CanvasPanel(layout: layout, model: model, navigation: navigation)
        case nil:
            EmptyPanel(title: L("Nothing selected"), text: L("Click any part of the trackpad drawing to choose what it does."))
        }
    }
}

struct PanelTitle: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 15, weight: .semibold)).accessibilityAddTraits(.isHeader)
            Text(detail).font(.system(size: 12)).softText().fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct EmptyPanel: View {
    let title: String
    let text: String
    var action: String?
    var perform: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            PanelTitle(title: title, detail: text)
            if let action { Button(action, action: perform) }
            Spacer()
        }
        .belowTitleBar(20)
    }
}

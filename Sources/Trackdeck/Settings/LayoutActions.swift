import TrackdeckCore
import SwiftUI

struct LayoutActions: View {
    let layout: PadLayout
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        Menu(L("Start from a Template")) {
            ForEach(PadTemplate.all) { template in
                Button(L(template.name)) { use(template) }
            }
        }
        Button(L("Duplicate for Another App…")) { navigation.sheet = .addLayout(source: layout) }
        Divider()
        Button(L("Import Layout…")) { LayoutFiles.importLayout(navigation) }
        Button(L("Export Layout…")) { LayoutFiles.export(layout, navigation) }
        if !model.isBase(layout.id) {
            Divider()
            Button(L("Rename…")) { navigation.renaming = layout.id }
            Button(L("Delete Layout"), role: .destructive) { model.deleteLayout(layout.id) }
        }
    }

    private func use(_ template: PadTemplate) {
        model.editLayout(layout.id, L("Use template")) { current in
            let fresh = template.instantiate(bundleID: current.bundleID)
            var next = fresh.copied(id: current.id, bundleID: current.bundleID)
            next.name = current.name
            current = next
        }
        navigation.zone = .canvas
        navigation.draft = nil
    }
}

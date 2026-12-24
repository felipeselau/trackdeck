import SwiftUI

struct SettingsSheet: View {
    let sheet: SettingsNavigation.Sheet
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        switch sheet {
        case .addLayout(let source): AddLayoutView(source: source, model: model, navigation: navigation)
        case .importReview(let layout): ImportReview(layout: layout, model: model, navigation: navigation)
        }
    }
}

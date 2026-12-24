import Foundation
import Observation
import TrackdeckCore

@MainActor
@Observable
final class SettingsNavigation {
    enum Place: Hashable { case layout(UUID), mouse, general }

    enum Sheet: Identifiable {
        case addLayout(source: PadLayout?)
        case importReview(PadLayout)

        var id: String {
            switch self {
            case .addLayout: "add"
            case .importReview: "import"
            }
        }
    }

    var place: Place
    var zone: PadZone? = .button(0) { didSet { showsInspector = true } }
    var mouseSpot = MouseSpot.drag(.up) { didSet { showsInspector = true } }
    var draft: ShapeDraft?
    var sheet: Sheet?
    var problem: String?
    var renaming: UUID?
    var showsInspector = true

    init(place: Place) { self.place = place }

    func open(_ id: UUID) {
        guard place != .layout(id) else { return }
        place = .layout(id)
        draft = nil
    }
}

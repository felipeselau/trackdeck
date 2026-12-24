import TrackdeckCore

@MainActor
extension MouseSpot {
    var title: String {
        switch self {
        case .click: L("Click")
        case .drag(.up): L("Drag up")
        case .drag(.down): L("Drag down")
        case .drag(.left): L("Drag left")
        case .drag(.right): L("Drag right")
        }
    }

    var detail: String {
        self == .click ? L("Press and let go without moving the mouse.") : L("Hold, move the mouse this way, then let go.")
    }
}

extension MouseGestures {
    func action(at spot: MouseSpot) -> PadAction? {
        switch spot {
        case .click: click
        case .drag(let direction): self[direction]
        }
    }

    mutating func set(_ action: PadAction?, at spot: MouseSpot) {
        switch spot {
        case .click: click = action
        case .drag(let direction): self[direction] = action ?? .none
        }
    }

    static let usualButtons = [2, 3, 4, thumbButton]

    @MainActor
    static func title(ofButton button: Int) -> String {
        switch button {
        case 2: L("Wheel button")
        case 3: L("Back button")
        case 4: L("Forward button")
        case thumbButton: L("Thumb button")
        default: L("Mouse button %d", button + 1)
        }
    }
}

@MainActor
extension SettingsModel {
    func editMouse(_ change: (inout MouseGestures) -> Void) {
        edit(L("Change mouse")) { change(&$0.mouse) }
    }

    func replaceMouseAction(_ old: PadAction?, with new: PadAction?, at spot: MouseSpot) {
        guard configuration.mouse.action(at: spot) == old else { return }
        editMouse { $0.set(new, at: spot) }
    }
}

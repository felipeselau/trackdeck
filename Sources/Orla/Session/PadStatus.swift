enum PadStatus: Equatable {
    case ready, off, needsPermission, inputUnavailable, noTrackpad

    @MainActor
    var title: String {
        switch self {
        case .ready: L("Ready")
        case .off: L("Turned off")
        case .needsPermission: L("Off until you allow %@", PermissionName.current)
        case .inputUnavailable: L("macOS is not sharing key presses")
        case .noTrackpad: L("No trackpad found")
        }
    }

    var symbol: String {
        switch self {
        case .ready: "checkmark.circle"
        case .off: "pause.circle"
        case .needsPermission: "lock.circle"
        case .inputUnavailable, .noTrackpad: "exclamationmark.triangle"
        }
    }
}

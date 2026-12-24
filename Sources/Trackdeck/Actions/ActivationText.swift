import TrackdeckCore

@MainActor
extension ActivationKey {
    var title: String {
        switch self {
        case .leftCommand: L("left ⌘")
        case .rightCommand: L("right ⌘")
        case .anyCommand: L("either ⌘")
        case .leftOption: L("left ⌥")
        case .rightOption: L("right ⌥")
        case .anyOption: L("either ⌥")
        case .leftControl: L("left ⌃")
        case .rightControl: L("right ⌃")
        case .anyControl: L("either ⌃")
        case .leftShift: L("left ⇧")
        case .rightShift: L("right ⇧")
        case .anyShift: L("either ⇧")
        case .function: "fn"
        default: rawValue.uppercased()
        }
    }

    var glyph: String {
        switch self {
        case .leftCommand, .rightCommand, .anyCommand: "⌘"
        case .leftOption, .rightOption, .anyOption: "⌥"
        case .leftControl, .rightControl, .anyControl: "⌃"
        case .leftShift, .rightShift, .anyShift: "⇧"
        case .function: "fn"
        default: rawValue.uppercased()
        }
    }

    var either: ActivationKey? {
        switch self {
        case .leftCommand, .rightCommand, .anyCommand: .anyCommand
        case .leftOption, .rightOption, .anyOption: .anyOption
        case .leftControl, .rightControl, .anyControl: .anyControl
        case .leftShift, .rightShift, .anyShift: .anyShift
        default: nil
        }
    }
}

@MainActor
extension Set<ActivationKey> {
    var title: String {
        if let hyperTitle { return hyperTitle }
        return ActivationKey.allCases.filter(contains).map(\.title).joined(separator: " + ")
    }

    private var hyperTitle: String? {
        let glyphs = Dictionary(grouping: self, by: \.glyph)
        let names = ["⌃", "⌥", "⌘", "⇧"].filter { glyphs[$0] != nil }
        guard names.starts(with: ["⌃", "⌥", "⌘"]), names.count == count else { return nil }
        return "hyper (\(names.joined()))"
    }
}

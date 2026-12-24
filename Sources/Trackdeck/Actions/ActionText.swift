import Foundation
import TrackdeckCore

@MainActor
extension PadAction {
    var title: String {
        switch self {
        case .none: L("Do nothing")
        case .system(let action): action.title
        case .keystroke(let combo): combo.display.isEmpty ? L("Shortcut not recorded") : combo.display
        case .typeText(let text): text.isEmpty ? L("Text not written") : L("Type “%@”", text.shortened)
        case .openFile(let path): path.isEmpty ? L("File not chosen") : L("Open %@", path.fileTitle)
        case .openLink(let link): link.isEmpty ? L("Link not written") : L("Open %@", link.linkTitle)
        case .runShortcut(let name): name.isEmpty ? L("Shortcut not named") : name
        }
    }

    var symbol: String {
        switch self {
        case .none: "circle.dashed"
        case .system(let action): action.symbol
        case .keystroke: "keyboard"
        case .typeText: "text.cursor"
        case .openFile: "arrow.up.forward.app"
        case .openLink: "link"
        case .runShortcut: "square.2.layers.3d"
        }
    }

    var kindTitle: String {
        switch self {
        case .none: L("Do nothing")
        case .system(let action): action.category.title
        case .keystroke: L("Keyboard shortcut")
        case .typeText: L("Type text")
        case .openFile: L("Open an app or file")
        case .openLink: L("Open a link")
        case .runShortcut: L("Run a Shortcut")
        }
    }

    var fullDescription: String {
        switch self {
        case .typeText(let text): text
        case .openFile(let path): path
        case .openLink(let link): link
        default: title
        }
    }
}

@MainActor
extension SliderFunction {
    var title: String {
        switch self {
        case .volume: L("Volume")
        case .brightness: L("Brightness")
        case .keyboardBrightness: L("Keyboard light")
        case .scroll: L("Scroll")
        case .zoom: L("Zoom")
        case .switchApps: L("Switch apps")
        case .switchTabs: L("Switch tabs")
        case .switchDesktops: L("Switch desktops")
        case .undoRedo: L("Undo and redo")
        case .seek: L("Skip in media")
        case .custom: L("Two actions")
        }
    }

    var symbol: String {
        switch self {
        case .volume: "speaker.wave.2"
        case .brightness: "sun.max"
        case .keyboardBrightness: "light.max"
        case .scroll: "arrow.up.and.down"
        case .zoom: "plus.magnifyingglass"
        case .switchApps: "square.stack.3d.down.right"
        case .switchTabs: "rectangle.stack"
        case .switchDesktops: "rectangle.split.3x1"
        case .undoRedo: "arrow.uturn.backward"
        case .seek: "goforward"
        case .custom: "plus.forwardslash.minus"
        }
    }

    var isCustom: Bool { if case .custom = self { true } else { false } }
}

@MainActor
extension PadEdge {
    var title: String {
        switch self {
        case .left: L("Left edge")
        case .right: L("Right edge")
        case .bottom: L("Bottom edge")
        }
    }
}

@MainActor
extension PadLayout {
    var displayName: String { bundleID.map { AppInfo.localized(name, for: $0) } ?? L("Every app") }
}

extension KeyCombo {
    var display: String { label.isEmpty ? "" : modifiers.symbols + label }
}

extension KeyModifiers {
    var symbols: String {
        var text = ""
        if contains(.function) { text += "fn " }
        if contains(.control) { text += "⌃" }
        if contains(.option) { text += "⌥" }
        if contains(.shift) { text += "⇧" }
        if contains(.command) { text += "⌘" }
        return text
    }
}

private extension String {
    var shortened: String {
        let line = replacingOccurrences(of: "\n", with: " ")
        return line.count > 24 ? line.prefix(23) + "…" : line
    }

    var fileTitle: String { ((self as NSString).lastPathComponent as NSString).deletingPathExtension }

    var linkTitle: String { URL(string: self)?.host() ?? shortened }
}

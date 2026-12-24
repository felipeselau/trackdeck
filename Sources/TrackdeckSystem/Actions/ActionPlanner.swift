import CoreGraphics
import Foundation
import TrackdeckCore

enum Level: Hashable, Sendable {
    case volume, brightness, keyboardBrightness
}

enum DockCommand: String, Sendable {
    case missionControl = "com.apple.expose.awake"
    case appWindows = "com.apple.expose.front.awake"
    case showDesktop = "com.apple.showdesktop.awake"
}

enum Effect: Equatable {
    case events([InputEvent])
    case changeLevel(Level, steps: Int, size: Double)
    case toggleMute
    case sleepDisplay
    case lockScreen(fallback: [InputEvent])
    case dock(DockCommand, fallback: [InputEvent])
    case switchApp(steps: Int)
    case returnToLastApp
    case openFile(URL)
    case openLink(URL)
    case runShortcut(arguments: [String])
}

struct ActionPlanner {
    static let maximumRepeats = 12
    static let levelStep = 1.0 / 16
    static let scrollStep = 40

    private enum MediaKey {
        static let play: Int32 = 16
        static let next: Int32 = 17
        static let previous: Int32 = 18
    }

    let keyboard: KeyboardMap

    func plan(_ action: PadAction) -> Effect? {
        switch action {
        case .none:
            return nil
        case .system(let system):
            return plan(system)
        case .keystroke(let combo):
            guard combo.keyCode < 128, !(54...63).contains(combo.keyCode) else { return nil }
            return .events([.key(KeyStroke(combo))])
        case .typeText(let text):
            return text.isEmpty ? nil : .events(TextChunker.events(for: text))
        case .openFile(let path):
            let expanded = (path as NSString).expandingTildeInPath
            guard expanded.hasPrefix("/") else { return nil }
            return .openFile(URL(fileURLWithPath: expanded))
        case .openLink(let link):
            return LinkPolicy.url(from: link).map(Effect.openLink)
        case .runShortcut(let name):
            guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !name.contains("\0") else { return nil }
            return .runShortcut(arguments: ["run", "--", name])
        }
    }

    func plan(_ function: SliderFunction, steps: Int) -> [Effect] {
        guard steps != 0 else { return [] }
        let isUp = steps > 0
        let count = steps == .min ? Self.maximumRepeats : min(abs(steps), Self.maximumRepeats)
        let signed = isUp ? count : -count
        let size = 1 / Double(max(function.detents, 1))
        switch function {
        case .volume: return [.changeLevel(.volume, steps: signed, size: size)]
        case .brightness: return [.changeLevel(.brightness, steps: signed, size: size)]
        case .keyboardBrightness: return [.changeLevel(.keyboardBrightness, steps: signed, size: size)]
        case .scroll: return [.events([.scroll(Int32(signed * Self.scrollStep))])]
        case .switchApps: return [.switchApp(steps: signed)]
        case .zoom: return repeated(.system(isUp ? .zoomIn : .zoomOut), count)
        case .switchTabs: return repeated(.system(isUp ? .nextTab : .previousTab), count)
        case .switchDesktops: return repeated(.system(isUp ? .desktopRight : .desktopLeft), count)
        case .undoRedo: return repeated(.system(isUp ? .redo : .undo), count)
        case .seek: return repeated(.system(isUp ? .seekForward : .seekBackward), count)
        case .custom(let up, let down): return repeated(isUp ? up : down, count)
        }
    }

    private func repeated(_ action: PadAction, _ count: Int) -> [Effect] {
        guard let effect = plan(action) else { return [] }
        switch effect {
        case .events(let events):
            return [.events(Array(repeating: events, count: count).flatMap { $0 })]
        case .changeLevel(let level, let steps, let size):
            return [.changeLevel(level, steps: steps * count, size: size)]
        case .switchApp(let steps):
            return [.switchApp(steps: steps * count)]
        case .toggleMute, .sleepDisplay, .lockScreen, .dock, .returnToLastApp, .openFile, .openLink, .runShortcut:
            return [effect]
        }
    }

    private func plan(_ action: SystemAction) -> Effect {
        switch action {
        case .playPause: .events([.media(MediaKey.play)])
        case .nextTrack: .events([.media(MediaKey.next)])
        case .previousTrack: .events([.media(MediaKey.previous)])
        case .volumeUp: .changeLevel(.volume, steps: 1, size: Self.levelStep)
        case .volumeDown: .changeLevel(.volume, steps: -1, size: Self.levelStep)
        case .mute: .toggleMute
        case .brightnessUp: .changeLevel(.brightness, steps: 1, size: Self.levelStep)
        case .brightnessDown: .changeLevel(.brightness, steps: -1, size: Self.levelStep)
        case .keyboardBrightnessUp: .changeLevel(.keyboardBrightness, steps: 1, size: Self.levelStep)
        case .keyboardBrightnessDown: .changeLevel(.keyboardBrightness, steps: -1, size: Self.levelStep)
        case .sleepDisplay: .sleepDisplay
        case .lockScreen: .lockScreen(fallback: [key("q", [.maskControl, .maskCommand])])
        case .screenshotFull: hot(.screenshotFull)
        case .screenshotArea: hot(.screenshotArea)
        case .screenshotPanel: hot(.screenshotPanel)
        case .missionControl: .dock(.missionControl, fallback: [.key(keyboard.hotKey(.missionControl))])
        case .appWindows: .dock(.appWindows, fallback: [.key(keyboard.hotKey(.appWindows))])
        case .showDesktop: .dock(.showDesktop, fallback: [.key(keyboard.hotKey(.showDesktop))])
        case .spotlight: hot(.spotlight)
        case .desktopLeft: hot(.desktopLeft)
        case .desktopRight: hot(.desktopRight)
        case .copy: press("c")
        case .paste: press("v")
        case .cut: press("x")
        case .undo: press("z")
        case .redo: press("z", [.maskCommand, .maskShift])
        case .selectAll: press("a")
        case .newTab: press("t")
        case .closeTab: press("w")
        case .reopenTab: press("t", [.maskCommand, .maskShift])
        case .nextTab: .events([.key(KeyStroke(48, .maskControl))])
        case .previousTab: .events([.key(KeyStroke(48, [.maskControl, .maskShift]))])
        case .back: press("[")
        case .forward: press("]")
        case .reload: press("r")
        case .minimize: press("m")
        case .fullScreen: press("f", [.maskControl, .maskCommand])
        case .nextApp: .switchApp(steps: 1)
        case .previousApp: .switchApp(steps: -1)
        case .lastApp: .returnToLastApp
        case .zoomIn: press("+")
        case .zoomOut: press("-")
        case .scrollUp: .events(glide(1))
        case .scrollDown: .events(glide(-1))
        case .seekForward: .events([.key(KeyStroke(124))])
        case .seekBackward: .events([.key(KeyStroke(123))])
        }
    }

    private func key(_ character: Character, _ flags: CGEventFlags) -> InputEvent {
        .key(keyboard.stroke(character, flags))
    }

    private func press(_ character: Character, _ flags: CGEventFlags = .maskCommand) -> Effect {
        .events([key(character, flags)])
    }

    private func hot(_ hotKey: SystemHotKey) -> Effect {
        .events([.key(keyboard.hotKey(hotKey))])
    }

    private func glide(_ direction: Int32) -> [InputEvent] {
        [48, 60, 60, 48, 36, 24, 16, 8].flatMap { [.scroll(direction * $0), .pause(milliseconds: 8)] }
    }
}

enum LinkPolicy {
    static let schemes: Set<String> = [
        "http", "https", "mailto", "tel", "sms", "facetime", "maps", "music", "podcasts",
        "spotify", "slack", "notion", "obsidian", "figma", "linear", "zoommtg",
    ]

    static func url(from text: String) -> URL? {
        let link = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !link.isEmpty, !link.contains(where: \.isNewline) else { return nil }
        if let url = URL(string: link), let scheme = url.scheme?.lowercased() {
            if ["http", "https"].contains(scheme) { return url.host?.isEmpty == false ? url : nil }
            if schemes.contains(scheme) { return url }
        }
        guard link.range(of: #"^(localhost|[\p{L}\p{N}-]+(\.[\p{L}\p{N}-]+)+)(:\d{1,5})?([/?#].*)?$"#, options: .regularExpression) != nil
        else { return nil }
        return URL(string: (link.hasPrefix("localhost") ? "http://" : "https://") + link)
    }
}

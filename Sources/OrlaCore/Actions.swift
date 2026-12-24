import Foundation

public enum SystemAction: String, Codable, Hashable, Sendable, CaseIterable {
    case playPause, nextTrack, previousTrack, volumeUp, volumeDown, mute
    case brightnessUp, brightnessDown, keyboardBrightnessUp, keyboardBrightnessDown
    case sleepDisplay, lockScreen, screenshotFull, screenshotArea, screenshotPanel
    case missionControl, appWindows, showDesktop, spotlight, desktopLeft, desktopRight
    case copy, paste, cut, undo, redo, selectAll
    case newTab, closeTab, reopenTab, nextTab, previousTab, back, forward, reload
    case minimize, fullScreen, nextApp, previousApp, lastApp
    case zoomIn, zoomOut, scrollUp, scrollDown, seekForward, seekBackward
}

public enum ActionCategory: String, Codable, Hashable, Sendable, CaseIterable {
    case media, screen, mac, editing, tabs
}

public struct KeyModifiers: OptionSet, Codable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let command = KeyModifiers(rawValue: 1)
    public static let option = KeyModifiers(rawValue: 2)
    public static let control = KeyModifiers(rawValue: 4)
    public static let shift = KeyModifiers(rawValue: 8)
    public static let function = KeyModifiers(rawValue: 16)
}

public struct KeyCombo: Codable, Hashable, Sendable {
    public var keyCode: UInt16
    public var modifiers: KeyModifiers
    public var label: String
    public init(keyCode: UInt16, modifiers: KeyModifiers, label: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.label = label
    }
}

public enum PadAction: Codable, Hashable, Sendable {
    case none
    case system(SystemAction)
    case keystroke(KeyCombo)
    case typeText(String)
    case openFile(path: String)
    case openLink(String)
    case runShortcut(name: String)
}

public enum SliderFunction: Codable, Hashable, Sendable {
    case volume, brightness, keyboardBrightness
    case scroll, zoom
    case switchApps, switchTabs, switchDesktops
    case undoRedo, seek
    case custom(up: PadAction, down: PadAction)
}

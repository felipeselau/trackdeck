import Foundation

public extension SystemAction {
    var category: ActionCategory {
        switch self {
        case .playPause, .nextTrack, .previousTrack, .volumeUp, .volumeDown, .mute, .seekForward, .seekBackward:
            .media
        case .brightnessUp, .brightnessDown, .keyboardBrightnessUp, .keyboardBrightnessDown,
             .sleepDisplay, .lockScreen, .screenshotFull, .screenshotArea, .screenshotPanel:
            .screen
        case .missionControl, .appWindows, .showDesktop, .spotlight, .desktopLeft, .desktopRight,
             .minimize, .fullScreen, .nextApp, .previousApp, .lastApp:
            .mac
        case .copy, .paste, .cut, .undo, .redo, .selectAll, .zoomIn, .zoomOut, .scrollUp, .scrollDown:
            .editing
        case .newTab, .closeTab, .reopenTab, .nextTab, .previousTab, .back, .forward, .reload:
            .tabs
        }
    }
}

public extension SliderFunction {
    static var builtIns: [SliderFunction] {
        [
            .volume, .brightness, .keyboardBrightness, .scroll, .zoom,
            .switchApps, .switchTabs, .switchDesktops, .undoRedo, .seek,
        ]
    }

    var detents: Int {
        switch self {
        case .volume, .brightness, .keyboardBrightness, .seek: 16
        case .scroll: 40
        case .undoRedo: 12
        case .zoom, .switchTabs, .custom: 10
        case .switchApps: 8
        case .switchDesktops: 4
        }
    }
}

public extension PadLayout {
    var sensitiveActions: [PadAction] {
        let sliders = PadEdge.allCases.compactMap(slider(on:)).flatMap { function -> [PadAction] in
            if case .custom(let up, let down) = function { return [up, down] }
            return []
        }
        var seen: Set<PadAction> = []
        return (sliders + buttons.map(\.action) + shapes.map(\.action)).filter {
            $0.isSensitive && seen.insert($0).inserted
        }
    }
}

private extension PadAction {
    var isSensitive: Bool {
        switch self {
        case .none, .system: false
        case .keystroke, .typeText, .openFile, .openLink, .runShortcut: true
        }
    }
}

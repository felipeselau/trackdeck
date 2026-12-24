import TrackdeckCore

@MainActor
extension SystemAction {
    var title: String {
        switch self {
        case .playPause: L("Play or pause")
        case .nextTrack: L("Next track")
        case .previousTrack: L("Previous track")
        case .volumeUp: L("Volume up")
        case .volumeDown: L("Volume down")
        case .mute: L("Mute")
        case .brightnessUp: L("Brightness up")
        case .brightnessDown: L("Brightness down")
        case .keyboardBrightnessUp: L("Keyboard light up")
        case .keyboardBrightnessDown: L("Keyboard light down")
        case .sleepDisplay: L("Turn display off")
        case .lockScreen: L("Lock screen")
        case .screenshotFull: L("Capture screen")
        case .screenshotArea: L("Capture area")
        case .screenshotPanel: L("Capture options")
        case .missionControl: L("Mission Control")
        case .appWindows: L("App windows")
        case .showDesktop: L("Show desktop")
        case .spotlight: L("Spotlight")
        case .desktopLeft: L("Desktop to the left")
        case .desktopRight: L("Desktop to the right")
        case .copy: L("Copy")
        case .paste: L("Paste")
        case .cut: L("Cut")
        case .undo: L("Undo")
        case .redo: L("Redo")
        case .selectAll: L("Select all")
        case .newTab: L("New tab")
        case .closeTab: L("Close tab")
        case .reopenTab: L("Reopen tab")
        case .nextTab: L("Next tab")
        case .previousTab: L("Previous tab")
        case .back: L("Back")
        case .forward: L("Forward")
        case .reload: L("Reload")
        case .minimize: L("Minimize window")
        case .fullScreen: L("Full screen")
        case .nextApp: L("Next app")
        case .previousApp: L("Previous app")
        case .lastApp: L("Last app used")
        case .zoomIn: L("Zoom in")
        case .zoomOut: L("Zoom out")
        case .scrollUp: L("Scroll up")
        case .scrollDown: L("Scroll down")
        case .seekForward: L("Skip forward")
        case .seekBackward: L("Skip back")
        }
    }

    var symbol: String {
        switch self {
        case .playPause: "playpause"
        case .nextTrack: "forward.end"
        case .previousTrack: "backward.end"
        case .volumeUp: "speaker.plus"
        case .volumeDown: "speaker.minus"
        case .mute: "speaker.slash"
        case .brightnessUp: "sun.max"
        case .brightnessDown: "sun.min"
        case .keyboardBrightnessUp: "light.max"
        case .keyboardBrightnessDown: "light.min"
        case .sleepDisplay: "moon.zzz"
        case .lockScreen: "lock"
        case .screenshotFull: "camera.viewfinder"
        case .screenshotArea: "rectangle.dashed"
        case .screenshotPanel: "camera.badge.ellipsis"
        case .missionControl: "rectangle.3.group"
        case .appWindows: "macwindow.on.rectangle"
        case .showDesktop: "menubar.dock.rectangle"
        case .spotlight: "magnifyingglass"
        case .desktopLeft: "arrow.left.square"
        case .desktopRight: "arrow.right.square"
        case .copy: "doc.on.doc"
        case .paste: "doc.on.clipboard"
        case .cut: "scissors"
        case .undo: "arrow.uturn.backward"
        case .redo: "arrow.uturn.forward"
        case .selectAll: "selection.pin.in.out"
        case .newTab: "plus.square.on.square"
        case .closeTab: "xmark.square"
        case .reopenTab: "clock.arrow.circlepath"
        case .nextTab: "arrow.right.to.line"
        case .previousTab: "arrow.left.to.line"
        case .back: "chevron.left"
        case .forward: "chevron.right"
        case .reload: "arrow.clockwise"
        case .minimize: "minus.rectangle"
        case .fullScreen: "arrow.up.left.and.arrow.down.right"
        case .nextApp: "square.stack.3d.forward.dottedline"
        case .previousApp: "square.stack.3d.down.right"
        case .lastApp: "arrow.left.arrow.right.square"
        case .zoomIn: "plus.magnifyingglass"
        case .zoomOut: "minus.magnifyingglass"
        case .scrollUp: "arrow.up"
        case .scrollDown: "arrow.down"
        case .seekForward: "goforward"
        case .seekBackward: "gobackward"
        }
    }
}

@MainActor
extension ActionCategory {
    var title: String {
        switch self {
        case .media: L("Media")
        case .screen: L("Screen")
        case .mac: L("Mac")
        case .editing: L("Editing")
        case .tabs: L("Tabs and pages")
        }
    }
}

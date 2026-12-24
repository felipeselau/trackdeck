import Foundation

public struct PadTemplate: Identifiable, Sendable {
    public enum Kind: String, Sendable { case general, app }

    public var id: String
    public var name: String
    public var kind: Kind
    public var bundleIDs: [String]
    public var layout: PadLayout

    public init(id: String, name: String, kind: Kind, bundleIDs: [String] = [], layout: PadLayout) {
        self.id = id
        self.name = name
        self.kind = kind
        self.bundleIDs = bundleIDs
        self.layout = layout
    }

    public func instantiate(bundleID: String?) -> PadLayout {
        var copy = layout.withFreshIdentity()
        copy.bundleID = bundleID
        return copy
    }

    public static let all: [PadTemplate] = general + apps
}

public extension Configuration {
    static var starter: Configuration {
        Configuration(base: PadLayout(
            name: "Everyday", left: .brightness, right: .volume,
            buttons: [.system(.previousTrack), .system(.playPause), .system(.nextTrack)].map { PadButton(action: $0) }
        ))
    }
}

extension PadLayout {
    func withFreshIdentity() -> PadLayout {
        var copy = self
        copy.id = UUID()
        for index in copy.buttons.indices { copy.buttons[index].id = UUID() }
        for index in copy.shapes.indices { copy.shapes[index].id = UUID() }
        return copy
    }
}

private extension PadTemplate {
    init(
        _ id: String, _ name: String, for bundleIDs: String...,
        left: SliderFunction? = nil, right: SliderFunction? = .volume, bottom: SliderFunction? = nil,
        buttons: [PadAction], weights: [Double] = []
    ) {
        self.init(
            id: id, name: name, kind: bundleIDs.isEmpty ? .general : .app, bundleIDs: bundleIDs,
            layout: PadLayout(
                name: name, left: left, right: right, bottom: bottom,
                buttons: buttons.enumerated().map { index, action in
                    PadButton(action: action, weight: weights.indices.contains(index) ? weights[index] : 1)
                }
            )
        )
    }

    static let general: [PadTemplate] = [
        PadTemplate(
            "media", "Media", left: .brightness, bottom: .seek,
            buttons: [.system(.previousTrack), .system(.playPause), .system(.nextTrack)], weights: [1, 2, 1]
        ),
        PadTemplate(
            "browsing", "Browsing", left: .zoom, right: .scroll, bottom: .switchTabs,
            buttons: [.system(.back), .system(.forward), .system(.newTab), .system(.closeTab), .system(.reopenTab)]
        ),
        PadTemplate(
            "writing", "Writing", left: .undoRedo, right: .scroll,
            bottom: .custom(up: .key("→", .option), down: .key("←", .option)),
            buttons: [
                .key("B", .command), .key("I", .command), .key("K", .command),
                .system(.copy), .system(.paste), .system(.selectAll),
            ]
        ),
        PadTemplate(
            "presenting", "Presenting", left: .brightness,
            buttons: [.key("←"), .key("→"), .key("B")], weights: [1, 2, 1]
        ),
        PadTemplate(
            "windows", "Windows and Desktops", left: .switchApps, bottom: .switchDesktops,
            buttons: [
                .system(.missionControl), .system(.appWindows), .system(.showDesktop),
                .system(.lastApp), .system(.minimize), .system(.fullScreen),
            ]
        ),
        PadTemplate(
            "reading", "Reading", left: .brightness, right: .scroll, bottom: .zoom,
            buttons: [.key("Space", .shift), .key("Space"), .system(.fullScreen)], weights: [1, 2, 1]
        ),
        PadTemplate(
            "capture", "Screenshots", left: .brightness, right: .zoom,
            buttons: [.system(.screenshotArea), .system(.screenshotFull), .system(.screenshotPanel)], weights: [2, 1, 1]
        ),
    ]

    static let apps: [PadTemplate] = [
        PadTemplate(
            "safari", "Safari", for: "com.apple.Safari", "com.apple.SafariTechnologyPreview",
            left: .zoom, right: .scroll, bottom: .switchTabs,
            buttons: [
                .system(.back), .system(.forward), .system(.newTab), .system(.reopenTab),
                .key("\\", [.shift, .command]), .key("R", [.shift, .command]),
            ]
        ),
        PadTemplate(
            "chrome", "Google Chrome", for: "com.google.Chrome", "com.google.Chrome.beta", "com.google.Chrome.canary",
            left: .zoom, right: .scroll, bottom: .switchTabs,
            buttons: [
                .system(.back), .system(.forward), .system(.newTab), .system(.reopenTab),
                .key("A", [.shift, .command]), .key("I", [.option, .command]),
            ]
        ),
        PadTemplate(
            "finder", "Finder", for: "com.apple.finder",
            right: .scroll, bottom: .switchTabs,
            buttons: [
                .system(.back), .key("↑", .command), .key("Y", .command), .key("N", [.shift, .command]),
                .key("L", [.option, .command]), .key(".", [.shift, .command]),
            ]
        ),
        PadTemplate(
            "notes", "Notes", for: "com.apple.Notes",
            left: .undoRedo, right: .scroll,
            buttons: [
                .key("N", .command), .key("T", [.shift, .command]), .key("H", [.shift, .command]),
                .key("L", [.shift, .command]), .key("U", [.shift, .command]), .key("F", [.option, .command]),
            ]
        ),
        PadTemplate(
            "mail", "Mail", for: "com.apple.mail",
            right: .scroll, bottom: .custom(up: .key("↓"), down: .key("↑")),
            buttons: [
                .key("N", .command), .key("R", .command), .key("R", [.shift, .command]),
                .key("F", [.shift, .command]), .key("A", [.control, .command]), .key("U", [.shift, .command]),
            ]
        ),
        PadTemplate(
            "music", "Music", for: "com.apple.Music",
            left: .brightness, bottom: .seek,
            buttons: [
                .system(.previousTrack), .system(.playPause), .system(.nextTrack),
                .key("L", .command), .key("U", [.option, .command]),
            ]
        ),
        PadTemplate(
            "spotify", "Spotify", for: "com.spotify.client",
            left: .scroll,
            buttons: [
                .system(.previousTrack), .system(.playPause), .system(.nextTrack),
                .key("S", .command), .key("R", .command), .key("K", .command),
            ]
        ),
        PadTemplate(
            "vscode", "Visual Studio Code", for: "com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.vscodium",
            left: .undoRedo, right: .scroll, bottom: .switchTabs,
            buttons: [
                .key("P", .command), .key("P", [.shift, .command]), .key("F", [.shift, .command]),
                .key("/", .command), .key("F12"), .key("`", .control), .key("B", .command),
            ]
        ),
        PadTemplate(
            "terminal", "Terminal", for: "com.apple.Terminal", "com.googlecode.iterm2",
            left: .zoom, right: .scroll, bottom: .custom(up: .key("↓"), down: .key("↑")),
            buttons: [
                .key("C", .control), .key("R", .control), .key("K", .command),
                .system(.newTab), .key("D", .command),
            ]
        ),
        PadTemplate(
            "figma", "Figma", for: "com.figma.Desktop",
            left: .undoRedo, right: .zoom,
            buttons: [
                .key("V"), .key("F"), .key("R"), .key("T"),
                .key("A", .shift), .key("K", [.option, .command]), .key("1", .shift), .key("2", .shift),
            ]
        ),
        PadTemplate(
            "xcode", "Xcode", for: "com.apple.dt.Xcode",
            left: .undoRedo, right: .scroll, bottom: .switchTabs,
            buttons: [
                .key("R", .command), .key(".", .command), .key("B", .command), .key("U", .command),
                .key("O", [.shift, .command]), .key("/", .command), .key("I", .control),
            ]
        ),
        PadTemplate(
            "slack", "Slack", for: "com.tinyspeck.slackmacgap",
            right: .scroll, bottom: .custom(up: .key("↓", .option), down: .key("↑", .option)),
            buttons: [
                .key("K", .command), .key("A", [.shift, .command]), .key("T", [.shift, .command]),
                .key("[", .command), .key("H", [.shift, .command]),
            ]
        ),
        PadTemplate(
            "zoom", "Zoom", for: "us.zoom.xos",
            left: .brightness,
            buttons: [
                .key("A", [.shift, .command]), .key("V", [.shift, .command]), .key("S", [.shift, .command]),
                .key("Y", .option), .key("H", [.shift, .command]),
            ]
        ),
        PadTemplate(
            "keynote", "Keynote", for: "com.apple.iWork.Keynote",
            left: .undoRedo, right: .zoom, bottom: .custom(up: .key("→"), down: .key("←")),
            buttons: [
                .key("P", [.option, .command]), .key("N", [.shift, .command]),
                .key("D", .command), .key("G", [.option, .command]),
            ]
        ),
        PadTemplate(
            "preview", "Preview", for: "com.apple.Preview",
            left: .zoom, right: .scroll, bottom: .custom(up: .key("↓", .option), down: .key("↑", .option)),
            buttons: [
                .key("A", [.shift, .command]), .key("H", [.control, .command]),
                .key("L", .command), .key("R", .command), .key("9", .command),
            ]
        ),
        PadTemplate(
            "calendar", "Calendar", for: "com.apple.iCal",
            right: .scroll, bottom: .custom(up: .key("→", .command), down: .key("←", .command)),
            buttons: [
                .key("N", .command), .key("T", .command),
                .key("1", .command), .key("2", .command), .key("3", .command),
            ]
        ),
    ]
}

private extension PadAction {
    static func key(_ label: String, _ modifiers: KeyModifiers = []) -> PadAction {
        guard let code = KeyName.codes[label] else { preconditionFailure("Unknown key \(label)") }
        return .keystroke(KeyCombo(keyCode: code, modifiers: modifiers, label: label))
    }
}

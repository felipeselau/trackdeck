import AppKit
import SwiftUI

@MainActor
enum SnapshotOptions {
    static var languages: [String] {
        let all = ["en", "pt-BR"]
        guard let chosen = UserDefaults.standard.string(forKey: "snapshotLanguage") else { return all }
        return all.filter { $0 == chosen }
    }

    static var looks: [SnapshotLook] {
        guard let chosen = UserDefaults.standard.string(forKey: "snapshotLook") else { return SnapshotLook.allCases }
        return SnapshotLook.allCases.filter { $0.rawValue == chosen }
    }

    static var zoom: CGFloat {
        let scale = UserDefaults.standard.double(forKey: "snapshotScale")
        return scale > 0 ? min(scale, 8) / screenScale : 1
    }

    static var screenScale: CGFloat { NSScreen.screens.first?.backingScaleFactor ?? 2 }

    static func use(_ language: String) {
        L10n.use(language)
        AppInfo.fixedNames = [
            "com.apple.Safari": "Safari",
            "com.apple.Music": language == "en" ? "Music" : "Música",
            "com.apple.mail": "Mail",
            "com.apple.Notes": language == "en" ? "Notes" : "Notas",
            "com.apple.iCal": language == "en" ? "Calendar" : "Calendário",
            "com.apple.Preview": language == "en" ? "Preview" : "Pré-Visualização",
        ]
    }
}

extension NSWindow {
    static let underWallpaper = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) - 4)

    func sharpen() {
        let scale = SnapshotOptions.screenScale * SnapshotOptions.zoom
        guard SnapshotOptions.zoom > 1, let root = contentView?.layer else { return }
        contentView?.layoutSubtreeIfNeeded()
        var layers = [root]
        while let layer = layers.popLast() {
            if layer.contentsScale < scale {
                layer.contentsScale = scale
                layer.setNeedsDisplay()
            }
            layers += layer.sublayers ?? []
        }
        CATransaction.flush()
    }
}

extension IndicatorPanel {
    static func snapshot(_ content: some View, size: CGSize, frame: NSRect, look: SnapshotLook) -> IndicatorPanel {
        let panel = IndicatorPanel()
        panel.appearance = NSAppearance(named: look.appearance)
        panel.setFrame(frame, display: false)
        let canvas = NSView(frame: NSRect(origin: .zero, size: frame.size))
        canvas.wantsLayer = true
        let hosting = NSHostingView(rootView: content)
        hosting.sizingOptions = []
        panel.contentView = canvas
        canvas.setBoundsSize(size)
        hosting.frame = NSRect(origin: .zero, size: size)
        canvas.addSubview(hosting)
        panel.setFrame(frame, display: true)
        return panel
    }
}

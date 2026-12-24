import AppKit
import SwiftUI

@MainActor
final class SnapshotDelegate: NSObject, NSApplicationDelegate {
    private let directory: URL

    private var languages: [String] {
        let all = ["en", "pt-BR"]
        guard let chosen = UserDefaults.standard.string(forKey: "snapshotLanguage") else { return all }
        return all.filter { $0 == chosen }
    }

    private var looks: [SnapshotLook] {
        guard let chosen = UserDefaults.standard.string(forKey: "snapshotLook") else { return SnapshotLook.allCases }
        return SnapshotLook.allCases.filter { $0.rawValue == chosen }
    }

    init(directory: URL) { self.directory = directory }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let only = UserDefaults.standard.string(forKey: "snapshotOnly") ?? ""
            for language in languages {
                L10n.use(language)
                for look in looks {
                    for scene in SnapshotScene.all() where scene.name.hasPrefix(only) && (look.isEveryday || scene.showsInContrast) {
                        await render(scene, look: look, language: language)
                    }
                }
            }
            NSApp.terminate(nil)
        }
    }

    private func render(_ scene: SnapshotScene, look: SnapshotLook, language: String) async {
        let stage = SnapshotStage()
        scene.prepare(stage)
        let content = scene.view(stage)
            .environment(\.controlActiveState, .key)
            .environment(\._colorSchemeContrast, look == .contrast ? .increased : .standard)
            .transaction { $0.disablesAnimations = true }
        let frame = NSRect(origin: NSPoint(x: 60, y: 60), size: scene.size)
        var windows: [NSWindow] = []
        if let ground = scene.ground {
            windows = [
                panel(content, frame: frame, look: look),
                panel(SnapshotGroundView(ground: ground), frame: frame, look: look),
            ]
        } else {
            let window = SnapshotWindow.make(
                size: scene.size, minimum: scene.size, title: AppIdentity.name, hasToolbar: scene.hasToolbar, content: content
            )
            if !scene.hasToolbar, scene.name.hasPrefix("sheet") {
                for kind in [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton] { window.standardWindowButton(kind)?.isHidden = true }
            }
            window.appearance = NSAppearance(named: look.appearance)
            window.setFrame(frame, display: true)
            windows = [window]
        }
        for window in windows {
            window.level = NSWindow.Level(rawValue: NSWindow.Level.normal.rawValue - 1)
            window.ignoresMouseEvents = true
        }
        windows.last?.orderBack(nil)
        if windows.count > 1 { windows[0].order(.above, relativeTo: windows[1].windowNumber) }
        try? await Task.sleep(for: .milliseconds(scene.hasToolbar ? 700 : 320))
        windows[0].makeFirstResponder(nil)
        try? await Task.sleep(for: .milliseconds(80))
        if let image = WindowCapture.image(of: windows, in: frame) {
            let url = directory.appendingPathComponent("\(scene.name)-\(look.rawValue)-\(language).png")
            try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: url)
        }
        for window in windows {
            window.orderOut(nil)
            window.contentViewController = nil
            window.contentView = nil
        }
    }

    private func panel(_ content: some View, frame: NSRect, look: SnapshotLook) -> NSWindow {
        let panel = IndicatorPanel()
        panel.appearance = NSAppearance(named: look.appearance)
        let hosting = NSHostingView(rootView: content)
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.setFrame(frame, display: true)
        return panel
    }
}

enum SnapshotLook: String, CaseIterable {
    case light, dark, contrast

    var isEveryday: Bool { self != .contrast }

    var appearance: NSAppearance.Name {
        switch self {
        case .light: .aqua
        case .dark: .darkAqua
        case .contrast: .accessibilityHighContrastAqua
        }
    }
}

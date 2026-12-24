import AppKit
import SwiftUI

@MainActor
final class SnapshotDelegate: NSObject, NSApplicationDelegate {
    private let directory: URL

    init(directory: URL) { self.directory = directory }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let only = UserDefaults.standard.string(forKey: "snapshotOnly") ?? ""
            for language in SnapshotOptions.languages {
                SnapshotOptions.use(language)
                for look in SnapshotOptions.looks {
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
        var frame = NSRect(origin: NSPoint(x: 60, y: 60), size: scene.size)
        var windows: [NSWindow] = []
        if let ground = scene.ground {
            let zoom = SnapshotOptions.zoom
            frame.size = CGSize(width: scene.size.width * zoom, height: scene.size.height * zoom)
            windows = [
                IndicatorPanel.snapshot(content, size: scene.size, frame: frame, look: look),
                IndicatorPanel.snapshot(SnapshotGroundView(ground: ground), size: scene.size, frame: frame, look: look),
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
        if scene.ground != nil { windows.forEach { $0.sharpen() } }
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

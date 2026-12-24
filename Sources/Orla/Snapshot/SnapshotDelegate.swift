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

    init(directory: URL) { self.directory = directory }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            for language in languages {
                L10n.use(language)
                for look in SnapshotLook.allCases {
                    for scene in SnapshotScene.all() where look.isEveryday || scene.showsInContrast {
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
        let window = SnapshotWindow(
            contentRect: NSRect(x: -9000, y: -9000, width: scene.size.width, height: scene.size.height),
            styleMask: [.borderless], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        Ice.forcesContrast = look == .contrast
        window.appearance = NSAppearance(named: look.appearance)
        window.backgroundColor = scene.isFloating ? .clear : .windowBackgroundColor
        window.isOpaque = !scene.isFloating
        let content = scene.view(stage)
            .environment(\.controlActiveState, .key)
            .environment(\._colorSchemeContrast, look == .contrast ? .increased : .standard)
            .transaction { $0.disablesAnimations = true }
        let view = NSHostingView(rootView: content)
        view.sizingOptions = []
        window.contentView = view
        window.setContentSize(scene.size)
        window.orderFrontRegardless()
        window.makeFirstResponder(nil)
        try? await Task.sleep(for: .milliseconds(260))
        window.makeFirstResponder(nil)
        try? await Task.sleep(for: .milliseconds(40))
        view.layoutSubtreeIfNeeded()
        write(view, size: scene.size, to: directory.appendingPathComponent("\(scene.name)-\(look.rawValue)-\(language).png"))
        window.orderOut(nil)
        window.contentView = nil
    }

    private func write(_ view: NSView, size: NSSize, to url: URL) {
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2),
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ) else { return }
        bitmap.size = size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        try? bitmap.representation(using: .png, properties: [:])?.write(to: url)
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

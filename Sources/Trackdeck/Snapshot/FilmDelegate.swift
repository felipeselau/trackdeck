import AppKit
import SwiftUI
import TrackdeckCore

struct FilmReel: Codable, Equatable {
    struct Finger: Codable, Equatable {
        let x: Double
        let y: Double
        let pixelX: Double
        let pixelY: Double
    }

    struct Frame: Codable, Equatable {
        let file: String
        let time: Double
        let finger: Finger?
    }

    let fps: Int
    let width: Int
    let height: Int
    let frames: [Frame]
}

struct FilmClock {
    static let fps = 60
    private var pending: ArraySlice<TouchFrame>
    private(set) var touch: PadPoint?

    init(_ frames: [TouchFrame]) { pending = frames[...] }

    static func count(for frames: [TouchFrame], tail: Double = 0.9) -> Int {
        Int((((frames.last?.time ?? 0) + tail) * Double(fps)).rounded(.up))
    }

    mutating func advance(to index: Int) -> [TouchFrame] {
        let time = (Double(index) + 0.5) / Double(Self.fps)
        let due = pending.prefix { $0.time < time }
        pending = pending.dropFirst(due.count)
        if let last = due.last { touch = last.touches.first?.position }
        return Array(due)
    }
}

@MainActor
final class FilmDelegate: NSObject, NSApplicationDelegate {
    private let directory: URL

    init(directory: URL) { self.directory = directory }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            let style: IndicatorStyle = UserDefaults.standard.string(forKey: "filmStyle") == "line" ? .minimal : .fullPad
            var isComplete = true
            for language in SnapshotOptions.languages {
                SnapshotOptions.use(language)
                for look in SnapshotOptions.looks where look.isEveryday {
                    let folder = directory.appendingPathComponent("\(style == .minimal ? "line" : "full")-\(look.rawValue)-\(language)")
                    do {
                        try await record(style, look: look, to: folder)
                    } catch {
                        isComplete = false
                        FileHandle.standardError.write(Data("\(folder.lastPathComponent): \(error)\n".utf8))
                    }
                }
            }
            exit(isComplete ? 0 : 1)
        }
    }

    private func record(_ style: IndicatorStyle, look: SnapshotLook, to folder: URL) async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let stage = SnapshotStage()
        let live = stage.session.live
        let size = IndicatorView.size(for: style, surface: live.surface)
        let zoom = SnapshotOptions.zoom
        let area = NSRect(x: 60, y: 60, width: size.width * zoom, height: size.height * zoom)
        let content = IndicatorView(live: live, style: style).transaction { $0.disablesAnimations = true }
        let panel = IndicatorPanel.snapshot(content, size: size, frame: area, look: look)
        panel.level = NSWindow.underWallpaper
        panel.orderBack(nil)
        defer { panel.orderOut(nil) }
        stage.session.begin()
        try await Task.sleep(for: .milliseconds(500))

        let script = DemoScript.frames(for: stage.base)
        var clock = FilmClock(script)
        var frames: [FilmReel.Frame] = []
        var pixels = CGSize.zero
        for index in 0 ..< FilmClock.count(for: script) {
            for touch in clock.advance(to: index) { stage.session.receive(touch, surface: .builtIn) }
            panel.contentView?.layoutSubtreeIfNeeded()
            panel.sharpen()
            CATransaction.flush()
            try await Task.sleep(for: .milliseconds(50))
            guard let image = WindowCapture.image(of: [panel], in: area),
                  let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
            else { throw CocoaError(.fileWriteUnknown) }
            let file = String(format: "%04d.png", index)
            try data.write(to: folder.appendingPathComponent(file))
            pixels = CGSize(width: image.width, height: image.height)
            let finger = clock.touch.map { Self.finger(at: $0, size: size, pixels: pixels) }
            frames.append(FilmReel.Frame(file: file, time: Double(index) / Double(FilmClock.fps), finger: finger))
        }
        let reel = FilmReel(fps: FilmClock.fps, width: Int(pixels.width), height: Int(pixels.height), frames: frames)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(reel).write(to: folder.appendingPathComponent("film.json"))
    }

    static func finger(at point: PadPoint, size: CGSize, pixels: CGSize) -> FilmReel.Finger {
        let margin = IndicatorView.margin
        let pad = PadGeometry(size: CGSize(width: size.width - margin * 2, height: size.height - margin * 2)).point(point)
        let scale = pixels.width / size.width
        return FilmReel.Finger(x: point.x, y: point.y, pixelX: (pad.x + margin) * scale, pixelY: (pad.y + margin) * scale)
    }
}

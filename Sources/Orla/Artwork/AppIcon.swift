import AppKit

@MainActor
enum AppIcon {
    static func export(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let suffix = scale == 2 ? "@2x" : ""
                let url = directory.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
                try? png(pixels: points * scale)?.write(to: url)
            }
        }
    }

    static func png(pixels: Int) -> Data? {
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        draw(isSmall: pixels <= 32)
        NSGraphicsContext.restoreGraphicsState()
        return bitmap.representation(using: .png, properties: [:])
    }

    private static func draw(isSmall: Bool) {
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
        shadow.shadowOffset = NSSize(width: 0, height: -10)
        shadow.shadowBlurRadius = 22
        shadow.set()
        NSColor(hex: 0xEDF6FA).setFill()
        tile.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState()
        tile.addClip()
        NSGradient(starting: NSColor(hex: 0xFBFEFF), ending: NSColor(hex: 0xD5E8F1))?.draw(in: tile.bounds, angle: -90)
        NSColor(hex: 0x1E50C8).setFill()
        NSRect(x: 100, y: 100, width: 168, height: 824).fill()
        NSColor(hex: 0xFFC21A).setFill()
        NSRect(x: 100, y: 100, width: 168, height: 470).fill()
        NSColor(hex: 0x0E2438).setFill()
        NSRect(x: 260, y: 100, width: isSmall ? 40 : 20, height: 824).fill()
        figure(isSmall: isSmall)
        NSGraphicsContext.restoreGraphicsState()
    }

    private static func figure(isSmall: Bool) {
        let rect = NSRect(x: 402, y: 290, width: 400, height: 400)
        if !isSmall {
            for drift in [0.07, -0.06] {
                let ghost = Figure.orla(in: rect, drift: drift)
                ghost.lineWidth = 18
                NSColor(hex: 0x1E50C8).withAlphaComponent(0.42).setStroke()
                ghost.stroke()
            }
        }
        let path = Figure.orla(in: rect)
        path.lineWidth = isSmall ? 78 : 44
        NSColor(hex: 0x1E50C8).setStroke()
        path.stroke()
    }
}

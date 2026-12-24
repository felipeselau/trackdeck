import AppKit

enum StatusIcon {
    static func image(isReady: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let pad = NSBezierPath(roundedRect: NSRect(x: 1.75, y: 3.25, width: 14.5, height: 11.5), xRadius: 2.5, yRadius: 2.5)
            pad.lineWidth = 1.5
            pad.stroke()
            if isReady {
                line(from: NSPoint(x: 5, y: 3.5), to: NSPoint(x: 5, y: 14.5), width: 1.3)
                let loop = Figure.orla(in: NSRect(x: 7.7, y: 5.4, width: 5.8, height: 5.8))
                loop.lineWidth = 1.3
                loop.stroke()
            } else {
                line(from: NSPoint(x: 5.5, y: 6), to: NSPoint(x: 12.5, y: 12), width: 1.5)
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func line(from start: NSPoint, to end: NSPoint, width: CGFloat) {
        let path = NSBezierPath()
        path.move(to: start)
        path.line(to: end)
        path.lineWidth = width
        path.lineCapStyle = .round
        path.stroke()
    }
}

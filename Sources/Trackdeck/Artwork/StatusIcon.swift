import AppKit

enum StatusIcon {
    static func image(isReady: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.set()
            let slider = piece(NSRect(x: 2, y: 2.5, width: 4.5, height: 13), radius: 2.25)
            outline(slider)
            if isReady {
                NSGraphicsContext.saveGraphicsState()
                slider.addClip()
                NSRect(x: 2, y: 2.5, width: 4.5, height: 8).fill()
                NSGraphicsContext.restoreGraphicsState()
            }
            let button = piece(NSRect(x: 8.5, y: 11.5, width: 7.5, height: 4), radius: 2)
            let canvas = piece(NSRect(x: 8.5, y: 2.5, width: 7.5, height: 7), radius: 2.25)
            if isReady {
                button.fill()
                canvas.fill()
            } else {
                outline(button)
                outline(canvas)
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    private static func piece(_ rect: NSRect, radius: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    }

    private static func outline(_ path: NSBezierPath) {
        NSGraphicsContext.saveGraphicsState()
        path.addClip()
        path.lineWidth = 2.4
        path.stroke()
        NSGraphicsContext.restoreGraphicsState()
    }
}

import AppKit

enum Figure {
    static func orla(in rect: NSRect, drift: CGFloat = 0) -> NSBezierPath {
        let path = NSBezierPath()
        for step in 0 ... 100 {
            let part = CGFloat(step) / 100
            let angle = (128 + part * 412) * .pi / 180
            let radius = 0.8 + part * 0.32 + drift * sin(angle * 2 + drift * 40)
            let point = NSPoint(
                x: rect.midX + rect.width / 2 * cos(angle) * radius + rect.width * drift * 0.3,
                y: rect.midY + rect.height / 2 * sin(angle) * radius
            )
            step == 0 ? path.move(to: point) : path.line(to: point)
        }
        path.lineCapStyle = .round
        path.lineJoinStyle = .round
        return path
    }
}

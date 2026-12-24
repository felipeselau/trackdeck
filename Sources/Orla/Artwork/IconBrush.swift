import AppKit
import CoreImage

@MainActor
struct IconBrush {
    let context: CGContext
    let isSmall: Bool

    static let space = CGColorSpace(name: CGColorSpace.displayP3) ?? CGColorSpaceCreateDeviceRGB()
    private static let filters = CIContext()

    static func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
        CGColor(
            colorSpace: space,
            components: [CGFloat(hex >> 16 & 0xFF) / 255, CGFloat(hex >> 8 & 0xFF) / 255, CGFloat(hex & 0xFF) / 255, alpha]
        ) ?? .black
    }

    static func capsule(_ rect: CGRect) -> CGPath { rounded(rect, min(rect.width, rect.height) / 2) }

    static func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    func clipped(to path: CGPath, _ draw: () -> Void) {
        context.saveGState()
        context.addPath(path)
        context.clip()
        draw()
        context.restoreGState()
    }

    func gradient(_ colors: [CGColor], from start: CGPoint, to end: CGPoint) {
        guard let gradient = CGGradient(colorsSpace: Self.space, colors: colors as CFArray, locations: nil) else { return }
        context.drawLinearGradient(gradient, start: start, end: end, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }

    func glow(_ color: CGColor, at center: CGPoint, radius: CGFloat) {
        let clear = color.copy(alpha: 0) ?? color
        guard let gradient = CGGradient(colorsSpace: Self.space, colors: [color, clear] as CFArray, locations: nil) else { return }
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    private var scale: CGFloat { hypot(context.ctm.a, context.ctm.b) }

    func shadow(of path: CGPath, _ color: CGColor, drop: CGFloat, blur: CGFloat) {
        context.saveGState()
        context.addRect(CGRect(x: -2048, y: -2048, width: 4096, height: 4096))
        context.addPath(path)
        context.clip(using: .evenOdd)
        context.setShadow(offset: CGSize(width: 0, height: -drop * scale), blur: blur * scale, color: color)
        context.setFillColor(.black)
        context.addPath(path)
        context.fillPath()
        context.restoreGState()
    }

    func frost(_ path: CGPath, radius: CGFloat) {
        guard let image = context.makeImage() else { return }
        let source = CIImage(cgImage: image)
        let blurred = source.clampedToExtent().applyingGaussianBlur(sigma: radius * scale).cropped(to: source.extent)
        guard let soft = Self.filters.createCGImage(blurred, from: source.extent, format: .RGBA8, colorSpace: Self.space) else { return }
        clipped(to: path) {
            context.concatenate(context.ctm.inverted())
            context.draw(soft, in: source.extent)
        }
    }

    func rim(_ path: CGPath, width: CGFloat, top: CGFloat, bottom: CGFloat) {
        let bounds = path.boundingBox
        clipped(to: path) {
            context.addPath(path)
            context.setLineWidth(width * 2)
            context.replacePathWithStrokedPath()
            context.clip()
            gradient(
                [Self.color(0xFFFFFF, top), Self.color(0xFFFFFF, bottom * 0.3), Self.color(0xFFFFFF, bottom)],
                from: CGPoint(x: bounds.midX, y: bounds.maxY), to: CGPoint(x: bounds.midX, y: bounds.minY)
            )
        }
    }

    func glass(_ path: CGPath, tint: [CGColor], shade: CGColor, drop: CGFloat = 16) {
        let bounds = path.boundingBox
        shadow(of: path, shade, drop: drop, blur: drop * 2.4)
        frost(path, radius: 22)
        clipped(to: path) {
            gradient(tint, from: CGPoint(x: bounds.midX, y: bounds.maxY), to: CGPoint(x: bounds.midX, y: bounds.minY))
        }
        if !isSmall { rim(path, width: 5, top: 0.95, bottom: 0.5) }
    }
}

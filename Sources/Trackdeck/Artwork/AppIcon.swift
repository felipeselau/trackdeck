import AppKit

@MainActor
enum AppIcon: String, CaseIterable {
    case zones = "icon-a"
    case touch = "icon-b"
    case faders = "icon-c"

    static let current = AppIcon.zones

    private static let tile = IconBrush.rounded(CGRect(x: 100, y: 100, width: 824, height: 824), 190)

    static func export(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let suffix = scale == 2 ? "@2x" : ""
                current.write(pixels: points * scale, to: directory.appendingPathComponent("icon_\(points)x\(points)\(suffix).png"))
            }
        }
    }

    static func exportIdentity(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        allCases.forEach { $0.write(pixels: 1024, to: directory.appendingPathComponent("\($0.rawValue).png")) }
        write(IdentitySheet.image(), to: directory.appendingPathComponent("icons.png"))
    }

    func image(pixels: Int) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: IconBrush.space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
        context.interpolationQuality = .high
        let brush = IconBrush(context: context, isSmall: pixels <= 32)
        brush.shadow(of: Self.tile, IconBrush.color(0x000000, 0.3), drop: 10, blur: 22)
        brush.clipped(to: Self.tile) {
            switch self {
            case .zones: ZonesIcon.draw(brush)
            case .touch: TouchIcon.draw(brush)
            case .faders: FadersIcon.draw(brush)
            }
        }
        if !brush.isSmall { brush.rim(Self.tile, width: 4, top: 0.6, bottom: 0.16) }
        return context.makeImage()
    }

    private func write(pixels: Int, to url: URL) { Self.write(image(pixels: pixels), to: url) }

    private static func write(_ image: CGImage?, to url: URL) {
        guard let image else { return }
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: url)
    }
}

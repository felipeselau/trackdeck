import AppKit

@MainActor
enum IdentitySheet {
    private static let sizes = [256, 128, 64, 32, 16]
    private static let size = CGSize(width: 1400, height: 1080)

    static func image() -> CGImage? {
        guard let context = CGContext(
            data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0,
            space: IconBrush.space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        for (column, hex) in [UInt32(0xF2F3F5), 0x1D1F23].enumerated() {
            let left = CGFloat(column) * size.width / 2
            context.setFillColor(IconBrush.color(hex))
            context.fill(CGRect(x: left, y: 0, width: size.width / 2, height: size.height))
            for (row, icon) in AppIcon.allCases.enumerated() {
                let middle = size.height - CGFloat(row) * 330 - 210
                var x = left + 50
                for pixels in sizes {
                    guard let image = icon.image(pixels: pixels) else { continue }
                    let side = CGFloat(pixels)
                    context.draw(image, in: CGRect(x: x, y: (middle - side / 2).rounded(), width: side, height: side))
                    x += side + 24
                }
            }
        }
        return context.makeImage()
    }
}

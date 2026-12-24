import AppKit

@MainActor
enum WindowCapture {
    private typealias Capture = @convention(c) (CGRect, CFArray, UInt32) -> Unmanaged<CGImage>?

    private static let capture: Capture? = {
        let library = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW)
        return dlsym(library, "CGWindowListCreateImageFromArray").map { unsafeBitCast($0, to: Capture.self) }
    }()

    static func image(of windows: [NSWindow], in frame: NSRect) -> CGImage? {
        guard let capture, let top = NSScreen.screens.first?.frame.maxY else { return nil }
        var numbers = windows.map { UnsafeRawPointer(bitPattern: $0.windowNumber) }
        guard let list = CFArrayCreate(nil, &numbers, numbers.count, nil) else { return nil }
        let area = CGRect(x: frame.minX, y: top - frame.maxY, width: frame.width, height: frame.height)
        return capture(area, list, 0)?.takeRetainedValue()
    }
}

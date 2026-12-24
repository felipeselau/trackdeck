import AppKit
import SwiftUI

class AppWindow: NSWindow {
    static func make(
        size: NSSize, minimum: NSSize, title: String, hasToolbar: Bool, content: some View
    ) -> Self {
        let window = Self(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = title
        window.isReleasedWhenClosed = false
        window.contentMinSize = minimum
        window.collectionBehavior.insert(.fullScreenNone)
        window.setAccessibilitySubrole(.dialog)
        window.titlebarAppearsTransparent = true
        if hasToolbar {
            let hosting = NSHostingController(rootView: content)
            hosting.sizingOptions = []
            hosting.sceneBridgingOptions = [.toolbars, .title]
            window.toolbarStyle = .unified
            window.contentViewController = hosting
        } else {
            window.titleVisibility = .hidden
            let hosting = NSHostingView(rootView: content.ignoresSafeArea())
            hosting.sizingOptions = []
            window.contentView = hosting
        }
        window.setContentSize(size)
        window.center()
        return window
    }

    override required init(
        contentRect: NSRect, styleMask: NSWindow.StyleMask, backing: NSWindow.BackingStoreType, defer flag: Bool
    ) {
        super.init(contentRect: contentRect, styleMask: styleMask, backing: backing, defer: flag)
    }
}

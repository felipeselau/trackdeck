import AppKit

final class SnapshotApplication: NSApplication {
    override var isActive: Bool { true }
}

final class SnapshotWindow: AppWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }

    override func constrainFrameRect(_ frame: NSRect, to screen: NSScreen?) -> NSRect { frame }

    @objc dynamic func hasKeyAppearance() -> Bool { true }
    @objc dynamic func hasMainAppearance() -> Bool { true }
    @objc dynamic func _hasActiveAppearance() -> Bool { true }
    @objc dynamic func _hasActiveControls() -> Bool { true }
    @objc dynamic func _hasKeyAppearance() -> Bool { true }
}

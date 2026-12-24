import AppKit

final class SnapshotApplication: NSApplication {
    override var isActive: Bool { true }
}

final class SnapshotWindow: NSWindow {
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }

    @objc dynamic func hasKeyAppearance() -> Bool { true }
    @objc dynamic func hasMainAppearance() -> Bool { true }
    @objc dynamic func _hasActiveAppearance() -> Bool { true }
    @objc dynamic func _hasActiveControls() -> Bool { true }
    @objc dynamic func _hasKeyAppearance() -> Bool { true }
}

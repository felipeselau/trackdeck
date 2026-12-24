import AppKit
import TrackdeckCore
import SwiftUI

final class IndicatorPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 300, height: 225),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    @objc dynamic func hasKeyAppearance() -> Bool { true }
    @objc dynamic func _hasKeyAppearance() -> Bool { true }
    @objc dynamic func _hasActiveAppearance() -> Bool { true }
    @objc dynamic func _hasActiveControls() -> Bool { true }
}

@MainActor
final class IndicatorController: PadIndicator {
    let panel = IndicatorPanel()
    private var hosting: NSHostingView<IndicatorView>?
    private var hideTask: Task<Void, Never>?

    func warmUp(_ live: PadLive, preferences: Preferences) {
        install(live, style: preferences.indicatorStyle)
        panel.contentView?.layoutSubtreeIfNeeded()
    }

    func show(_ live: PadLive, preferences: Preferences) {
        hideTask?.cancel()
        guard preferences.indicatorStyle != .hidden else {
            panel.orderOut(nil)
            return
        }
        install(live, style: preferences.indicatorStyle)
        panel.setFrame(frame(for: live, preferences: preferences), display: true)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0
            panel.animator().alphaValue = 1
        }
        let opens = !panel.isVisible && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.orderFrontRegardless()
        if opens { swell() }
    }

    static func shrunk(_ layer: CALayer) -> CATransform3D {
        let x = layer.bounds.width * (0.5 - layer.anchorPoint.x)
        let y = layer.bounds.height * (0.5 - layer.anchorPoint.y)
        let moved = CATransform3DMakeTranslation(x, y, 0)
        return CATransform3DTranslate(CATransform3DScale(moved, 0.94, 0.94, 1), -x, -y, 0)
    }

    private func swell() {
        guard let layer = panel.contentView?.layer else { return }
        let animation = CABasicAnimation(keyPath: "sublayerTransform")
        animation.fromValue = Self.shrunk(layer)
        animation.toValue = CATransform3DIdentity
        animation.duration = 0.18
        animation.timingFunction = CAMediaTimingFunction(controlPoints: 0.2, 0.9, 0.3, 1)
        layer.add(animation, forKey: "swell")
    }

    func hide(afterOutcome: Bool) {
        hideTask?.cancel()
        guard panel.isVisible else { return }
        hideTask = Task { [weak self] in
            if afterOutcome { try? await Task.sleep(for: .milliseconds(700)) }
            guard !Task.isCancelled else { return }
            await self?.fade()
        }
    }

    private func fade() async {
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            await NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.12
                panel.animator().alphaValue = 0
            }
        }
        guard !Task.isCancelled else { return }
        panel.orderOut(nil)
    }

    private func install(_ live: PadLive, style: IndicatorStyle) {
        let view = IndicatorView(live: live, style: style)
        if let hosting {
            hosting.rootView = view
        } else {
            let created = NSHostingView(rootView: view)
            created.sizingOptions = []
            panel.contentView = created
            hosting = created
        }
    }

    private func frame(for live: PadLive, preferences: Preferences) -> NSRect {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        let area = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = IndicatorView.size(for: preferences.indicatorStyle, surface: live.surface)
        guard preferences.indicatorPlacement == .besidePointer else {
            return NSRect(x: area.midX - size.width / 2, y: area.minY + 32 - IndicatorView.margin, width: size.width, height: size.height)
        }
        let gap = 28.0 - IndicatorView.margin
        let edge = 8.0 - IndicatorView.margin
        let fitsRight = pointer.x + gap + size.width <= area.maxX
        let x = fitsRight ? pointer.x + gap : pointer.x - gap - size.width
        let y = min(max(pointer.y - size.height / 2, area.minY + edge), area.maxY - size.height - edge)
        return NSRect(x: max(area.minX + edge, x), y: y, width: size.width, height: size.height)
    }
}

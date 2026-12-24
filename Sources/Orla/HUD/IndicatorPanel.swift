import AppKit
import OrlaCore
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
        hasShadow = true
        ignoresMouseEvents = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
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
        panel.orderFrontRegardless()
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
            return NSRect(x: area.midX - size.width / 2, y: area.minY + 32, width: size.width, height: size.height)
        }
        let gap = 28.0
        let fitsRight = pointer.x + gap + size.width <= area.maxX
        let x = fitsRight ? pointer.x + gap : pointer.x - gap - size.width
        let y = min(max(pointer.y - size.height / 2, area.minY + 8), area.maxY - size.height - 8)
        return NSRect(x: max(area.minX + 8, x), y: y, width: size.width, height: size.height)
    }
}

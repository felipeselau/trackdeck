import AppKit
import TrackdeckSystem

@MainActor
final class StatusItemController: NSObject, NSMenuDelegate {
    private let session: PadSession
    private let model: SettingsModel
    private let openSettings: () -> Void
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    init(session: PadSession, model: SettingsModel, openSettings: @escaping () -> Void) {
        self.session = session
        self.model = model
        self.openSettings = openSettings
        super.init()
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        item.menu = menu
        refreshIcon()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let status = label(session.status.title)
        status.image = NSImage(systemSymbolName: session.status.symbol, accessibilityDescription: nil)
        menu.addItem(status)
        menu.addItem(label(L("Layout: %@", session.currentLayoutName)))
        menu.addItem(.separator())
        let toggle = command(L("Use the Pad"), #selector(togglePad))
        toggle.state = model.preferences.isEnabled ? .on : .off
        menu.addItem(toggle)
        if session.status == .needsPermission {
            menu.addItem(command(L("Allow %@…", PermissionName.current), #selector(allow)))
        }
        menu.addItem(.separator())
        menu.addItem(command(L("Settings…"), #selector(settings), ","))
        menu.addItem(command(L("Quit {app}"), #selector(quit), "q"))
    }

    private func label(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func command(_ title: String, _ action: Selector, _ key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private func refreshIcon() {
        withObservationTracking {
            item.button?.image = StatusIcon.image(isReady: session.status == .ready)
            item.button?.setAccessibilityLabel("\(AppIdentity.name), \(session.status.title)")
        } onChange: { [weak self] in
            Task { @MainActor in self?.refreshIcon() }
        }
    }

    @objc private func togglePad() { model.setPreferences { $0.isEnabled.toggle() } }

    @objc private func settings() { openSettings() }

    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func allow() {
        Accessibility.prompt()
        Accessibility.openSettings()
    }
}

import AppKit

@MainActor
enum MainMenu {
    static func make(target: AppDelegate) -> NSMenu {
        let menu = NSMenu()
        menu.addItem(submenu(AppIdentity.name, [
            item(L("About {app}"), #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
            .separator(),
            item(L("Settings…"), #selector(AppDelegate.openSettings(_:)), ",", target: target),
            .separator(),
            item(L("Hide {app}"), #selector(NSApplication.hide(_:)), "h"),
            .separator(),
            item(L("Quit {app}"), #selector(NSApplication.terminate(_:)), "q"),
        ]))
        menu.addItem(submenu(L("Edit"), [
            item(L("Undo"), Selector(("undo:")), "z"),
            item(L("Redo"), Selector(("redo:")), "Z"),
            .separator(),
            item(L("Cut"), #selector(NSText.cut(_:)), "x"),
            item(L("Copy"), #selector(NSText.copy(_:)), "c"),
            item(L("Paste"), #selector(NSText.paste(_:)), "v"),
            item(L("Select all"), #selector(NSText.selectAll(_:)), "a"),
        ]))
        let window = submenu(L("Window"), [
            item(L("Close"), #selector(NSWindow.performClose(_:)), "w"),
            item(L("Minimize window"), #selector(NSWindow.performMiniaturize(_:)), "m"),
            item(L("Zoom"), #selector(NSWindow.performZoom(_:)), ""),
        ])
        menu.addItem(window)
        NSApp.windowsMenu = window.submenu
        return menu
    }

    private static func submenu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
        let parent = NSMenuItem()
        let menu = NSMenu(title: title)
        items.forEach(menu.addItem)
        parent.submenu = menu
        return parent
    }

    private static func item(_ title: String, _ action: Selector, _ key: String, target: AnyObject? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = target
        return item
    }
}

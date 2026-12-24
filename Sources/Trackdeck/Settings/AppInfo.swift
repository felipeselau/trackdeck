import AppKit

struct AppInfo: Identifiable, Hashable {
    let bundleID: String
    let name: String
    var id: String { bundleID }

    @MainActor
    static func running() -> [AppInfo] {
        let own = Bundle.main.bundleIdentifier
        var seen = Set<String>()
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap { app in
                guard let id = app.bundleIdentifier, id != own, seen.insert(id).inserted else { return nil }
                return AppInfo(bundleID: id, name: app.localizedName ?? id)
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    static func at(_ url: URL) -> AppInfo? {
        guard let id = Bundle(url: url)?.bundleIdentifier else { return nil }
        return AppInfo(bundleID: id, name: FileManager.default.displayName(atPath: url.path).withoutAppSuffix)
    }

    @MainActor
    static func icon(for bundleID: String?) -> NSImage? {
        guard let bundleID, let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        return NSWorkspace.shared.icon(forFile: url.path)
    }

    @MainActor static var fixedNames: [String: String] = [:]
    @MainActor private static var names: [String: (file: String, shown: String)] = [:]

    @MainActor
    static func localized(_ name: String, for bundleID: String) -> String {
        if let fixed = fixedNames[bundleID] { return fixed }
        if let known = names[bundleID] { return known.file == name ? known.shown : name }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID), let app = at(url) else { return name }
        names[bundleID] = (url.deletingPathExtension().lastPathComponent, app.name)
        return localized(name, for: bundleID)
    }

    @MainActor
    static func name(for bundleID: String) -> String? {
        fixedNames[bundleID] ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID).flatMap(at)?.name
    }
}

private extension String {
    var withoutAppSuffix: String { hasSuffix(".app") ? String(dropLast(4)) : self }
}

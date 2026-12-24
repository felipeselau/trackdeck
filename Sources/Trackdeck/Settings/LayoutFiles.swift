import AppKit
import TrackdeckCore
import UniformTypeIdentifiers

@MainActor
enum LayoutFiles {
    static func export(_ layout: PadLayout, _ navigation: SettingsNavigation) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "\(layout.displayName).\(AppIdentity.name.lowercased()).json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try ConfigurationStore.exportLayout(layout).write(to: url, options: .atomic)
        } catch {
            navigation.problem = L("The layout could not be exported. %@", error.localizedDescription)
        }
    }

    static func importLayout(_ navigation: SettingsNavigation) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size < 20_000_000 else { throw CocoaError(.fileReadTooLarge) }
            navigation.sheet = .importReview(try ConfigurationStore.importLayout(Data(contentsOf: url)))
        } catch {
            navigation.problem = L("“%@” is not a layout {app} can read.", url.lastPathComponent)
        }
    }
}

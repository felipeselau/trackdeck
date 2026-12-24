import Foundation

public enum SettingsMigration {
    public static let formerFolder = "Orla"
    private static let file = "configuration.json"

    public static func adoptFormerSettings(in support: URL, as folder: String) {
        let manager = FileManager.default
        let current = support.appendingPathComponent(folder, isDirectory: true)
        let former = support.appendingPathComponent(formerFolder, isDirectory: true).appendingPathComponent(file)
        guard !manager.fileExists(atPath: current.path), manager.fileExists(atPath: former.path) else { return }
        let draft = support.appendingPathComponent(".\(folder)-\(UUID().uuidString)", isDirectory: true)
        do {
            try manager.createDirectory(at: draft, withIntermediateDirectories: false)
            try manager.copyItem(at: former, to: draft.appendingPathComponent(file))
            try manager.moveItem(at: draft, to: current)
        } catch {
            try? manager.removeItem(at: draft)
        }
    }
}

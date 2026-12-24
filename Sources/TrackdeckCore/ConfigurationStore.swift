import Foundation

public final class ConfigurationStore {
    public struct LoadResult {
        public var configuration: Configuration
        public var recoveredFrom: URL?

        public init(configuration: Configuration, recoveredFrom: URL? = nil) {
            self.configuration = configuration
            self.recoveredFrom = recoveredFrom
        }
    }

    private let directory: URL
    private var hasUnreadableFileInPlace = false

    public init(directory: URL) { self.directory = directory }

    private var file: URL { directory.appendingPathComponent("configuration.json") }

    public func load() -> LoadResult {
        guard FileManager.default.fileExists(atPath: file.path) else { return LoadResult(configuration: .starter) }
        if let configuration = readConfiguration() { return LoadResult(configuration: configuration) }
        do {
            return LoadResult(configuration: .starter, recoveredFrom: try setFileAside())
        } catch {
            hasUnreadableFileInPlace = true
            return LoadResult(configuration: .starter, recoveredFrom: file)
        }
    }

    public func save(_ configuration: Configuration) throws {
        if hasUnreadableFileInPlace {
            if FileManager.default.fileExists(atPath: file.path) { _ = try setFileAside() }
            hasUnreadableFileInPlace = false
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(configuration)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: file, options: .atomic)
    }

    public static func exportLayout(_ layout: PadLayout) throws -> Data { try LayoutFile.encode(layout) }

    public static func importLayout(_ data: Data) throws -> PadLayout { try LayoutFile.decode(data) }

    private func readConfiguration() -> Configuration? {
        guard let data = try? Data(contentsOf: file),
              let configuration = try? JSONDecoder().decode(Configuration.self, from: data),
              configuration.version <= Configuration.currentVersion else { return nil }
        return configuration
    }

    private func setFileAside() throws -> URL {
        let aside = directory.appendingPathComponent("configuration-unreadable-\(UUID().uuidString).json")
        try FileManager.default.moveItem(at: file, to: aside)
        return aside
    }
}

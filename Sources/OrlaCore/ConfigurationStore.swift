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

    public init(directory: URL) { self.directory = directory }

    public func load() -> LoadResult { LoadResult(configuration: .starter) }
    public func save(_ configuration: Configuration) throws {}
    public static func exportLayout(_ layout: PadLayout) throws -> Data { try JSONEncoder().encode(layout) }
    public static func importLayout(_ data: Data) throws -> PadLayout { try JSONDecoder().decode(PadLayout.self, from: data) }
}

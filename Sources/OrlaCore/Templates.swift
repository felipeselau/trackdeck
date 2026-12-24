import Foundation

public struct PadTemplate: Identifiable, Sendable {
    public enum Kind: String, Sendable { case general, app }

    public var id: String
    public var name: String
    public var kind: Kind
    public var bundleIDs: [String]
    public var layout: PadLayout

    public init(id: String, name: String, kind: Kind, bundleIDs: [String] = [], layout: PadLayout) {
        self.id = id
        self.name = name
        self.kind = kind
        self.bundleIDs = bundleIDs
        self.layout = layout
    }

    public func instantiate(bundleID: String?) -> PadLayout { layout }

    public static let all: [PadTemplate] = []
}

public extension Configuration {
    static var starter: Configuration { Configuration(base: PadLayout(name: "Base")) }
}

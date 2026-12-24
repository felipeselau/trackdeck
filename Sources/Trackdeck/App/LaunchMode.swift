import Foundation

enum LaunchMode {
    case normal
    case demo
    case snapshot(URL)
    case film(URL)
    case icon(URL)
    case identity(URL)

    static func parse(_ arguments: [String]) -> LaunchMode {
        func value(after flag: String) -> URL? {
            guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
            return URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
        }
        if let directory = value(after: "--snapshot") { return .snapshot(directory) }
        if let directory = value(after: "--film") { return .film(directory) }
        if let directory = value(after: "--icon") { return .icon(directory) }
        if let directory = value(after: "--identity") { return .identity(directory) }
        return arguments.contains("--demo") ? .demo : .normal
    }
}

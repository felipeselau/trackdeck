import Foundation

@MainActor
enum PermissionName {
    static var current: String { name(for: ProcessInfo.processInfo.operatingSystemVersion) }

    static func name(for version: OperatingSystemVersion) -> String {
        switch (version.majorVersion, version.minorVersion) {
        case (..<27, _): L("Accessibility")
        case (27, ..<3): L("Device Control and Data Access")
        default: L("System & App Protection Override")
        }
    }
}

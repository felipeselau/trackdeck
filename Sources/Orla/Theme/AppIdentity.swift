import Foundation

enum AppIdentity {
    static let name = value("CFBundleDisplayName")
    static let settingsFolder = value("AppSettingsFolder")

    private static func value(_ key: String) -> String {
        Bundle.main.object(forInfoDictionaryKey: key) as? String ?? ProcessInfo.processInfo.processName
    }
}

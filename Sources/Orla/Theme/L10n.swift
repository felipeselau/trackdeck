import Foundation

@MainActor
enum L10n {
    static var bundle = Bundle.main

    static func use(_ language: String) {
        guard let path = Bundle.main.path(forResource: language, ofType: "lproj"), let found = Bundle(path: path) else { return }
        bundle = found
    }
}

@MainActor
func L(_ key: String, _ arguments: CVarArg...) -> String {
    let format = L10n.bundle.localizedString(forKey: key, value: key, table: nil)
    guard !arguments.isEmpty else { return format.replacingOccurrences(of: "{app}", with: AppIdentity.name) }
    let name = AppIdentity.name.replacingOccurrences(of: "%", with: "%%")
    return String(format: format.replacingOccurrences(of: "{app}", with: name), arguments: arguments)
}

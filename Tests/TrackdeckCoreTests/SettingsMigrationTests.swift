import Foundation
import Testing
@testable import TrackdeckCore

@Suite final class SettingsMigrationTests {
    private let support = FileManager.default.temporaryDirectory.appending(path: "migration-\(UUID().uuidString)")
    private var former: URL { support.appending(path: "Orla") }
    private var current: URL { support.appending(path: "Trackdeck") }

    init() throws { try FileManager.default.createDirectory(at: support, withIntermediateDirectories: true) }

    deinit { try? FileManager.default.removeItem(at: support) }

    private var personal: Configuration {
        var configuration = Configuration.starter
        configuration.preferences.activationKeys = [.leftControl, .leftOption, .leftCommand]
        configuration.preferences.hasCompletedOnboarding = true
        configuration.base.buttons = [PadButton(action: .typeText("hello")), PadButton(action: .openLink("https://example.com"))]
        return configuration
    }

    private func adopt() { SettingsMigration.adoptFormerSettings(in: support, as: "Trackdeck") }

    private func names() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: support.path).sorted() }

    @Test func theHyperKeyAndButtonsSurvive() throws {
        try ConfigurationStore(directory: former).save(personal)
        let before = try Data(contentsOf: former.appending(path: "configuration.json"))
        adopt()
        let result = ConfigurationStore(directory: current).load()
        #expect(result.recoveredFrom == nil)
        #expect(result.configuration.preferences.activationKeys == [.leftControl, .leftOption, .leftCommand])
        #expect(result.configuration.preferences.hasCompletedOnboarding)
        #expect(result.configuration.base.buttons.map(\.action) == [.typeText("hello"), .openLink("https://example.com")])
        #expect(try Data(contentsOf: former.appending(path: "configuration.json")) == before)
        #expect(try names() == ["Orla", "Trackdeck"])
    }

    @Test func itHappensOnlyOnce() throws {
        try ConfigurationStore(directory: former).save(personal)
        adopt()
        try ConfigurationStore(directory: current).save(.starter)
        adopt()
        #expect(ConfigurationStore(directory: current).load().configuration.base.buttons.count == 3)
    }

    @Test func aNewPersonStartsFresh() throws {
        adopt()
        #expect(try names().isEmpty)
    }

    @Test func layoutsExportedUnderTheFormerNameStillImport() throws {
        let data = try ConfigurationStore.exportLayout(personal.base)
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(text.contains("\"trackdeck-layout\""))
        let former = Data(text.replacingOccurrences(of: "trackdeck-layout", with: "orla-layout").utf8)
        #expect(try ConfigurationStore.importLayout(former).buttons.map(\.action) == personal.base.buttons.map(\.action))
    }
}

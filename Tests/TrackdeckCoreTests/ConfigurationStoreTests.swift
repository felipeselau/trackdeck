import Foundation
import Testing
@testable import TrackdeckCore

@Suite struct ConfigurationStoreTests {
    private let directory = FileManager.default.temporaryDirectory.appending(path: "trackdeck-\(UUID().uuidString)")

    private func files() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []).sorted()
    }

    private func savedFile() throws -> URL {
        let store = ConfigurationStore(directory: directory)
        try store.save(.starter)
        return directory.appending(path: try #require(files().first))
    }

    private func expectSetAside(_ contents: Data) throws {
        let file = try savedFile()
        try contents.write(to: file)
        let store = ConfigurationStore(directory: directory)
        let result = store.load()
        #expect(result.configuration.base.buttons.count == 3)
        let aside = try #require(result.recoveredFrom)
        #expect(try Data(contentsOf: aside) == contents)
        try store.save(.starter)
        #expect(try Data(contentsOf: aside) == contents)
        #expect(ConfigurationStore(directory: directory).load().recoveredFrom == nil)
        try FileManager.default.removeItem(at: directory)
    }

    @Test func anOlderFileWithMissingKeysStillLoads() throws {
        let file = try savedFile()
        var json = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
        json["appLayouts"] = nil
        json["version"] = nil
        json["preferences"] = ["sensitivity": 1.5]
        try JSONSerialization.data(withJSONObject: json).write(to: file)
        let result = ConfigurationStore(directory: directory).load()
        #expect(result.recoveredFrom == nil)
        var expected = Preferences()
        expected.sensitivity = 1.5
        #expect(result.configuration.preferences == expected)
        #expect(result.configuration.appLayouts.isEmpty)
        #expect(result.configuration.version == 1)

        json["preferences"] = nil
        try JSONSerialization.data(withJSONObject: json).write(to: file)
        #expect(ConfigurationStore(directory: directory).load().configuration.preferences == Preferences())
        try FileManager.default.removeItem(at: directory)
    }

    @Test func aMissingFileGivesTheStarter() {
        let result = ConfigurationStore(directory: directory).load()
        #expect(result.recoveredFrom == nil)
        #expect(result.configuration.base.name == Configuration.starter.base.name)
    }

    @Test func whatIsSavedIsWhatIsLoaded() throws {
        var configuration = Configuration.starter
        configuration.preferences.activationKeys = [.function, .leftControl]
        configuration.preferences.sensitivity = 1.7
        configuration.appLayouts = PadTemplate.all.map { $0.instantiate(bundleID: $0.bundleIDs.first) }
        configuration.base.shapes = [ShapeBinding(
            name: "Tick", samples: [Stroke(points: [PadPoint(x: 0.1, y: 0.2), PadPoint(x: 0.31, y: 0.4)])], action: .typeText("ok ✓")
        )]
        try ConfigurationStore(directory: directory).save(configuration)
        try ConfigurationStore(directory: directory).save(configuration)
        #expect(files().count == 1)
        let result = ConfigurationStore(directory: directory).load()
        #expect(result.configuration == configuration)
        #expect(result.recoveredFrom == nil)
        try FileManager.default.removeItem(at: directory)
    }

    @Test func aCorruptedFileIsSetAside() throws {
        try expectSetAside(Data("{ \"version\": 1, \"base\": ".utf8))
        try expectSetAside(Data())
    }

    @Test func anUnknownValueDoesNotDestroyTheFile() throws {
        let text = try String(contentsOf: savedFile(), encoding: .utf8)
        try expectSetAside(Data(text.replacingOccurrences(of: "playPause", with: "teleport").utf8))
    }

    @Test func aNewerVersionDoesNotDestroyTheFile() throws {
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: savedFile()))
        var root = try #require(object as? [String: Any])
        root["version"] = 99
        try expectSetAside(JSONSerialization.data(withJSONObject: root))
    }

    @Test func settingAsideTwiceKeepsBothFiles() throws {
        let file = try savedFile()
        try Data("first".utf8).write(to: file)
        let first = try #require(ConfigurationStore(directory: directory).load().recoveredFrom)
        try Data("second".utf8).write(to: file)
        let second = try #require(ConfigurationStore(directory: directory).load().recoveredFrom)
        #expect(first != second)
        #expect(try String(contentsOf: first, encoding: .utf8) == "first")
        #expect(try String(contentsOf: second, encoding: .utf8) == "second")
        try FileManager.default.removeItem(at: directory)
    }

    @Test func savingWhereItCannotWriteThrows() throws {
        try Data().write(to: directory)
        #expect(throws: (any Error).self) { try ConfigurationStore(directory: directory).save(.starter) }
        try FileManager.default.removeItem(at: directory)
    }
}

@Suite struct LayoutExchangeTests {
    private func sample() -> PadLayout {
        PadLayout(
            name: "Mine", bundleID: "com.apple.Safari", left: .scroll,
            bottom: .custom(up: .typeText("a"), down: .openLink("https://example.com/x")),
            buttons: [
                PadButton(action: .keystroke(KeyCombo(keyCode: 8, modifiers: .command, label: "C")), weight: 2),
                PadButton(action: .openLink("")),
            ],
            shapes: [ShapeBinding(
                name: "Tick", samples: [Stroke(points: [PadPoint(x: 0.1, y: 0.2), PadPoint(x: 0.4, y: 0.4)])], action: .system(.copy)
            )]
        )
    }

    private func rejects(_ change: (inout PadLayout) -> Void) throws -> Bool {
        var layout = sample()
        change(&layout)
        let data = try ConfigurationStore.exportLayout(layout)
        return (try? ConfigurationStore.importLayout(data)) == nil
    }

    @Test func aLayoutSurvivesTheTripWithFreshIdentity() throws {
        let original = sample()
        var imported = try ConfigurationStore.importLayout(ConfigurationStore.exportLayout(original))
        #expect(imported.id != original.id)
        #expect(imported.buttons[0].id != original.buttons[0].id)
        imported.id = original.id
        for index in imported.buttons.indices { imported.buttons[index].id = original.buttons[index].id }
        for index in imported.shapes.indices { imported.shapes[index].id = original.shapes[index].id }
        #expect(imported == original)
    }

    @Test func countsAndSizesAreLimited() throws {
        #expect(try !rejects { _ in })
        #expect(try rejects { $0.buttons = (0..<9).map { _ in PadButton(action: .none) } })
        #expect(try rejects { $0.shapes = Array(repeating: $0.shapes[0], count: 500) })
        #expect(try rejects { $0.shapes[0].samples = Array(repeating: $0.shapes[0].samples[0], count: 100) })
        #expect(try rejects { $0.shapes[0].samples = [Stroke(points: Array(repeating: PadPoint(x: 0, y: 0), count: 10_000))] })
        #expect(try rejects { $0.name = String(repeating: "x", count: 5_000) })
        #expect(try rejects { $0.buttons[0].action = .typeText(String(repeating: "x", count: 200_000)) })
        #expect(throws: (any Error).self) { try ConfigurationStore.importLayout(Data(count: 20_000_000)) }
    }

    @Test func numbersMustMakeSense() throws {
        #expect(try rejects { $0.buttons[0].weight = -1 })
        #expect(try rejects { $0.buttons[0].weight = 1e300 })
        #expect(try rejects { $0.shapes[0].samples[0].points[0].x = 1e200 })
    }

    @Test(arguments: ["file:///Applications/Calculator.app", "javascript:alert(1)", "JavaScript:alert(1)", " file:///etc", "data:text/html,x"])
    func linksThatReachIntoTheMacAreRefused(_ link: String) throws {
        #expect(try rejects { $0.buttons[1].action = .openLink(link) })
        #expect(try rejects { $0.bottom = .custom(up: .none, down: .openLink(link)) })
    }

    @Test func aKeyLabelCannotLieAboutTheKey() throws {
        var layout = sample()
        layout.buttons[0].action = .keystroke(KeyCombo(keyCode: 12, modifiers: .command, label: "C"))
        let imported = try ConfigurationStore.importLayout(ConfigurationStore.exportLayout(layout))
        #expect(imported.buttons[0].action == .keystroke(KeyCombo(keyCode: 12, modifiers: .command, label: "Q")))
    }

    @Test func anEmptyKeyLabelCannotHideAKey() throws {
        var layout = sample()
        layout.buttons[0].action = .keystroke(KeyCombo(keyCode: 12, modifiers: .command, label: ""))
        let imported = try ConfigurationStore.importLayout(ConfigurationStore.exportLayout(layout))
        #expect(imported.buttons[0].action == .keystroke(KeyCombo(keyCode: 12, modifiers: .command, label: "Q")))
    }

    @Test func invisibleCharactersInNamesAreRemoved() throws {
        var layout = sample()
        layout.name = "Sa\u{202E}fe\nname\u{0}"
        #expect(try ConfigurationStore.importLayout(ConfigurationStore.exportLayout(layout)).name == "Safename")
    }

    @Test func otherFilesAndNewerVersionsAreRefused() throws {
        #expect(throws: (any Error).self) { try ConfigurationStore.importLayout(Data("{}".utf8)) }
        #expect(throws: (any Error).self) { try ConfigurationStore.importLayout(Data("hello".utf8)) }
        let object = try JSONSerialization.jsonObject(with: ConfigurationStore.exportLayout(sample()))
        var root = try #require(object as? [String: Any])
        root["version"] = 99
        let data = try JSONSerialization.data(withJSONObject: root)
        #expect(throws: (any Error).self) { try ConfigurationStore.importLayout(data) }
    }
}

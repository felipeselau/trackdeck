import Foundation
import TrackdeckCore
import Testing
@testable import Trackdeck

@MainActor
struct SettingsModelTests {
    private let old = PadAction.typeText("old")
    private let edited = PadAction.typeText("edited")

    private func model(_ store: ConfigurationStore? = nil) -> SettingsModel {
        let buttons = [PadButton(action: old), PadButton(action: .system(.copy))]
        return SettingsModel(store: store, fallback: Configuration(base: PadLayout(name: "Base", buttons: buttons)))
    }

    @Test func lateEditOfARemovedButtonIsDropped() {
        let model = model()
        let base = model.configuration.base
        model.removeButton(0, in: base.id)
        model.replaceAction(old, with: edited, ofButton: base.buttons[0].id, in: base.id)
        #expect(model.configuration.base.buttons.map(\.action) == [.system(.copy)])
    }

    @Test func lateEditFollowsItsButtonWhenItMoves() {
        let model = model()
        let base = model.configuration.base
        model.moveButton(0, to: 1, in: base.id)
        model.replaceAction(old, with: edited, ofButton: base.buttons[0].id, in: base.id)
        #expect(model.configuration.base.buttons.map(\.action) == [.system(.copy), edited])
    }

    @Test func lateEditDoesNotOverwriteANewerChoice() {
        let model = model()
        let base = model.configuration.base
        model.setButtonAction(.system(.mute), at: 0, in: base.id)
        model.replaceAction(old, with: edited, ofButton: base.buttons[0].id, in: base.id)
        #expect(model.configuration.base.buttons[0].action == .system(.mute))
    }

    @Test func lateSliderEditDoesNotOverwriteANewerChoice() {
        let model = model()
        let id = model.configuration.base.id
        let first = SliderFunction.custom(up: old, down: .none)
        model.setSlider(first, on: .left, in: id)
        model.replaceSlider(first, with: .custom(up: edited, down: .none), on: .left, in: id)
        #expect(model.configuration.base.left == .custom(up: edited, down: .none))
        model.setSlider(.volume, on: .left, in: id)
        model.replaceSlider(.custom(up: edited, down: .none), with: first, on: .left, in: id)
        #expect(model.configuration.base.left == .volume)
    }

    @Test func undoBringsBackADeletedLayout() {
        let model = model()
        model.undoManager.groupsByEvent = false
        model.undoManager.beginUndoGrouping()
        let id = model.place(PadLayout(name: "Notes"), for: "com.example.notes")
        model.undoManager.endUndoGrouping()
        model.undoManager.beginUndoGrouping()
        model.deleteLayout(id)
        model.undoManager.endUndoGrouping()
        #expect(model.configuration.appLayouts.isEmpty)
        model.undoRemoval()
        #expect(model.layout(id)?.bundleID == "com.example.notes")
    }

    @Test func quittingSavesTheEditStillInAField() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let model = SettingsModel(store: ConfigurationStore(directory: directory))
        let base = model.configuration.base
        let button = base.buttons[0]
        model.pendingEdit = { model.replaceAction(button.action, with: edited, ofButton: button.id, in: base.id) }
        let session = PadSession(
            model: model, performer: RecordingPerformer(), touch: Bench().touch, monitor: nil,
            frontmost: nil, indicator: nil, tick: {}
        )
        session.shutDown()
        #expect(ConfigurationStore(directory: directory).load().configuration.base.buttons[0].action == edited)
    }

    @Test func demoLoginToggleStaysInMemory() {
        let login = LoginItem(isRehearsal: model().isRehearsal)
        login.set(true)
        #expect(login.isOn)
        #expect(!login.needsApproval)
    }
}

import TrackdeckCore
import SwiftUI

@MainActor
struct SnapshotScene {
    let name: String
    let size: NSSize
    var ground: SnapshotGround?
    var hasToolbar = false
    var showsInContrast = false
    let prepare: (SnapshotStage) -> Void
    let view: (SnapshotStage) -> AnyView

    static func all() -> [SnapshotScene] { settings() + teaching() + sheets() + onboarding() + indicators() }

    static func window(
        _ name: String, small: Bool = false, contrast: Bool = false, prepare: @escaping (SnapshotStage) -> Void
    ) -> SnapshotScene {
        let size = small ? NSSize(width: 980, height: 600) : NSSize(width: 1120, height: 700)
        return SnapshotScene(name: name, size: size, hasToolbar: true, showsInContrast: contrast, prepare: prepare) { stage in
            AnyView(SettingsRoot(session: stage.session, model: stage.model, navigation: stage.navigation))
        }
    }

    private static func settings() -> [SnapshotScene] {
        [
            window("settings-button", contrast: true) { $0.navigation.zone = .button(1) },
            window("settings-slider") { $0.navigation.zone = .slider(.left) },
            window("settings-custom-slider") {
                $0.model.setSlider(.custom(up: .system(.nextTab), down: .system(.previousTab)), on: .right, in: $0.base.id)
                $0.navigation.zone = .slider(.right)
            },
            window("settings-shapes") { $0.navigation.zone = .canvas },
            window("settings-off-zones", small: true) { stage in
                stage.model.editLayout(stage.base.id, "") {
                    $0.left = nil
                    $0.bottom = nil
                    $0.buttons = []
                    $0.isCanvasEnabled = false
                }
                stage.navigation.zone = .button(0)
            },
            window("settings-shapes-empty") { stage in
                stage.model.editLayout(stage.base.id, "") { $0.shapes = [] }
                stage.navigation.zone = .canvas
            },
            window("settings-eight-buttons", small: true) { stage in
                while stage.base.buttons.count < 8 { _ = stage.model.addButton(in: stage.base.id) }
                stage.navigation.zone = .button(7)
            },
            window("settings-shortcut", small: true) { stage in
                let combo = KeyCombo(keyCode: 35, modifiers: [.command, .shift], label: "P")
                stage.model.setButtonAction(.keystroke(combo), at: 0, in: stage.base.id)
                stage.navigation.zone = .button(0)
            },
            window("settings-app-layout") { stage in
                if let first = stage.model.configuration.appLayouts.first {
                    stage.navigation.open(first.id)
                    stage.navigation.renaming = first.id
                }
            },
            window("settings-live") { $0.slide(.left) },
            window("settings-no-permission", small: true) { $0.session.status = .needsPermission },
            window("settings-errors", small: true, prepare: fail),
            window("settings-deleted") { stage in
                if let last = stage.model.configuration.appLayouts.last { stage.model.deleteLayout(last.id) }
            },
            window("general", contrast: true) { $0.navigation.place = .general },
        ]
    }

    private static func fail(_ stage: SnapshotStage) {
        stage.model.showSaveProblem(L("The disk is full."))
        stage.model.recoveredFrom = URL(fileURLWithPath: "/tmp/old.json")
        stage.session.status = .noTrackpad
    }

    private static func teaching() -> [SnapshotScene] {
        [
            window("teach-start") { $0.navigation.draft = ShapeDraft() },
            window("teach-errors", small: true) { stage in
                fail(stage)
                stage.navigation.draft = ShapeDraft()
            },
            window("teach-ready") { stage in
                stage.model.editLayout(stage.base.id, "") { $0.shapes.removeFirst() }
                let draft = ShapeDraft()
                draft.name = L("Infinity")
                draft.action = .system(.showDesktop)
                Exemplar.loops.forEach { draft.add($0, surface: .builtIn) }
                stage.navigation.draft = draft
            },
            window("teach-conflict", small: true) { stage in
                let draft = ShapeDraft()
                (stage.base.shapes.first?.samples ?? []).prefix(2).forEach { draft.add($0, surface: .builtIn) }
                draft.add(Stroke(points: [PadPoint(x: 0.5, y: 0.5), PadPoint(x: 0.501, y: 0.5)]), surface: .builtIn)
                stage.navigation.draft = draft
            },
        ]
    }

    private static func onboarding() -> [SnapshotScene] {
        [
            step("first-run-1-welcome", .welcome) { _ in },
            step("first-run-2-key", .key) { _ in },
            step("first-run-3-permission", .permission) { $0.session.status = .needsPermission },
            step("first-run-3-allowed", .permission) { _ in },
            step("first-run-4-practice", .practice) {
                $0.session.status = .needsPermission
                $0.slide(.left)
            },
            step("first-run-5-mouse", .mouse) { _ in },
        ]
    }

    private static func step(
        _ name: String, _ step: OnboardingFlow.Step, prepare: @escaping (SnapshotStage) -> Void
    ) -> SnapshotScene {
        SnapshotScene(name: name, size: NSSize(width: 880, height: 500), prepare: { stage in
            stage.flow.step = step
            stage.model.editLayout(stage.base.id, "") { $0.shapes = [] }
            prepare(stage)
        }, view: { stage in
            AnyView(OnboardingView(session: stage.session, model: stage.model, flow: stage.flow) {})
        })
    }
}

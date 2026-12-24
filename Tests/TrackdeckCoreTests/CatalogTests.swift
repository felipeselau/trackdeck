import Foundation
import Testing
@testable import TrackdeckCore

@Suite struct CatalogTests {
    @Test(arguments: [
        (SystemAction.playPause, ActionCategory.media), (.mute, .media), (.seekForward, .media),
        (.brightnessUp, .screen), (.screenshotArea, .screen), (.lockScreen, .screen),
        (.missionControl, .mac), (.nextApp, .mac), (.minimize, .mac),
        (.copy, .editing), (.undo, .editing), (.zoomIn, .editing),
        (.newTab, .tabs), (.reload, .tabs), (.back, .tabs),
    ])
    func actionsAreInTheCategoryAPersonWouldLookIn(_ action: SystemAction, _ category: ActionCategory) {
        #expect(action.category == category)
    }

    @Test func everyCategoryHasActions() {
        for category in ActionCategory.allCases {
            #expect(SystemAction.allCases.contains { $0.category == category })
        }
    }

    @Test func everySliderFunctionButCustomIsBuiltIn() {
        #expect(SliderFunction.builtIns.count == 10)
        #expect(Set(SliderFunction.builtIns).count == 10)
    }

    @Test func detentsSuitTheFunction() {
        #expect(SliderFunction.volume.detents == 16)
        #expect(SliderFunction.scroll.detents > SliderFunction.volume.detents)
        #expect(SliderFunction.switchDesktops.detents < SliderFunction.volume.detents)
        #expect(SliderFunction.custom(up: .none, down: .none).detents > 0)
    }

    @Test func sensitiveActionsAreListedFromEveryPartOnce() {
        let combo = PadAction.keystroke(KeyCombo(keyCode: 8, modifiers: .command, label: "C"))
        let layout = PadLayout(
            name: "Mixed", left: .custom(up: .typeText("up"), down: .system(.undo)), right: .volume,
            bottom: .custom(up: combo, down: .openLink("https://example.com")),
            buttons: [PadButton(action: .openFile(path: "/tmp/a")), PadButton(action: combo), PadButton(action: .none)],
            shapes: [ShapeBinding(name: "S", samples: [], action: .runShortcut(name: "Go"))]
        )
        #expect(layout.sensitiveActions == [
            .typeText("up"), combo, .openLink("https://example.com"), .openFile(path: "/tmp/a"), .runShortcut(name: "Go"),
        ])
    }
}

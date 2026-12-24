import Foundation
import Testing
@testable import TrackdeckCore

@Suite struct DragEngineTests {
    private func drag(_ x: Double, _ y: Double, steps: Int = 20) -> [DragDirection] {
        var engine = DragEngine()
        return (0 ..< steps).compactMap { engine.move(right: x, down: y, at: Double($0) * 0.01) }
    }

    @Test func eachDirectionFiresOnce() {
        #expect(drag(0, -5) == [.up])
        #expect(drag(0, 5) == [.down])
        #expect(drag(-5, 0) == [.left])
        #expect(drag(5, 1) == [.right])
    }

    @Test func aShortOrDiagonalDragFiresNothing() {
        #expect(drag(1, 0).isEmpty)
        #expect(drag(5, 5).isEmpty)
        #expect(drag(.nan, 5).isEmpty)
    }

    @Test func aPauseAllowsAnotherDrag() {
        var engine = DragEngine()
        #expect(engine.move(right: 50, down: 0, at: 0) == .right)
        #expect(engine.move(right: -90, down: 0, at: 0.1) == nil)
        #expect(engine.heading == nil)
        #expect(engine.move(right: -10, down: 0, at: 0.5) == nil)
        #expect(engine.heading == .left)
        #expect(engine.move(right: -40, down: 0, at: 0.6) == .left)
    }

    @Test func sensitivityChangesHowFarTheDragGoes() {
        func distance(_ sensitivity: Double) -> Int? {
            var engine = DragEngine(sensitivity: sensitivity)
            return (1 ... 200).first { engine.move(right: 1, down: 0, at: Double($0) * 0.01) != nil }
        }
        #expect(distance(1) == 40 && distance(2) == 20 && distance(0.5) == 80)
        #expect(distance(0) == 40 && distance(.nan) == 40)
    }

    @Test func aTrembleIsNotADrag() {
        var engine = DragEngine()
        for step in 0 ..< 20 { _ = engine.move(right: step.isMultiple(of: 2) ? 2 : -2, down: 1 - Double(step % 3), at: Double(step) * 0.01) }
        #expect(!engine.isDeliberate && !engine.hasFired)
    }
}

@Suite struct MouseGesturesTests {
    @Test func everyPresetNavigatesTheMac() {
        for preset in [MouseGestures.anyMouse, .masterPreset] {
            #expect(DragDirection.allCases.map { preset[$0] } == [
                .system(.missionControl), .system(.appWindows), .system(.desktopLeft), .system(.desktopRight),
            ])
        }
    }

    @Test func anyMouseWorksWithItsWheelAndKeepsItsClicks() {
        #expect(MouseGestures.anyMouse.buttons.contains(2))
        #expect(MouseGestures.anyMouse.click == nil)
    }

    @Test func aPresetKeepsHowTheGestureIsStarted() {
        var mouse = MouseGestures()
        mouse.usesActivationKey = false
        mouse[.up] = .none
        mouse.excludedApps = ["com.example.draw"]
        mouse.sensitivity = 2
        let next = mouse.adopting(.masterPreset)
        #expect(!next.usesActivationKey && next.buttons == [5] && next[.up] == .system(.missionControl))
        #expect(next.excludedApps == ["com.example.draw"] && next.sensitivity == 2)
    }

    @Test func choicesSurviveSaving() throws {
        var mouse = MouseGestures.masterPreset
        mouse.buttons = []
        mouse[.left] = .typeText("x")
        mouse.excludedApps = ["com.example.draw"]
        mouse.sensitivity = 1.5
        #expect(try JSONDecoder().decode(MouseGestures.self, from: JSONEncoder().encode(mouse)) == mouse)
    }

    @Test func buttonsThatCannotBeUsedAreDropped() throws {
        let decoded = try JSONDecoder().decode(MouseGestures.self, from: Data(#"{"buttons": [0, 1, 2, 99]}"#.utf8))
        #expect(decoded.buttons == [2])
    }

    @Test func settingsFromBeforeTheMouseStillLoad() throws {
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(Configuration.starter)) as? [String: Any])
        json["mouse"] = nil
        let old = try JSONDecoder().decode(Configuration.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.mouse == .anyMouse)
    }
}

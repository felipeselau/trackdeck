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

    @Test func aTrembleIsNotADrag() {
        var engine = DragEngine()
        for step in 0 ..< 20 { _ = engine.move(right: step.isMultiple(of: 2) ? 2 : -2, down: 1 - Double(step % 3), at: Double(step) * 0.01) }
        #expect(!engine.isDeliberate && !engine.hasFired)
    }
}

@Suite struct MouseGesturesTests {
    @Test func thePresetNavigatesTheMac() {
        let preset = MouseGestures.masterPreset
        #expect(DragDirection.allCases.map { preset[$0] } == [
            .system(.missionControl), .system(.appWindows), .system(.desktopLeft), .system(.desktopRight),
        ])
    }

    @Test func anotherButtonKeepsItsOrdinaryClick() {
        var mouse = MouseGestures()
        mouse.choose(button: 2)
        #expect(mouse.button == 2 && mouse.click == nil)
        mouse.click = .system(.copy)
        mouse.choose(button: 2)
        #expect(mouse.click == .system(.copy))
    }

    @Test func choicesSurviveSaving() throws {
        var mouse = MouseGestures()
        mouse.choose(button: nil)
        mouse[.left] = .typeText("x")
        #expect(try JSONDecoder().decode(MouseGestures.self, from: JSONEncoder().encode(mouse)) == mouse)
    }

    @Test func aButtonThatCannotBeUsedIsDropped() throws {
        let decoded = try JSONDecoder().decode(MouseGestures.self, from: Data(#"{"button": 0}"#.utf8))
        #expect(decoded.button == nil)
    }

    @Test func settingsFromBeforeTheMouseStillLoad() throws {
        var json = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(Configuration.starter)) as? [String: Any])
        json["mouse"] = nil
        let old = try JSONDecoder().decode(Configuration.self, from: JSONSerialization.data(withJSONObject: json))
        #expect(old.mouse == .masterPreset)
    }
}

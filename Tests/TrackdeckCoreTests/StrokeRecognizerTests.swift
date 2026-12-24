import Foundation
import Testing
@testable import TrackdeckCore

@Suite struct StrokeRecognizerTests {
    private func taught(_ drawings: [Drawing], seed: UInt64 = 1) -> [ShapeBinding] {
        var random = SeededGenerator(seed: seed)
        return drawings.map { $0.binding(using: &random) }
    }

    @Test(arguments: Drawing.allCases)
    func recognisesHandDrawnVariations(_ drawing: Drawing) {
        let shapes = taught(Drawing.allCases)
        let expected = shapes.first { $0.name == drawing.rawValue }?.id
        let recognizer = StrokeRecognizer(shapes: shapes, surface: .builtIn)
        var random = SeededGenerator(seed: 77)
        var hits = 0
        var wrong = 0
        for _ in 0..<100 {
            if case .match(let id, let confidence) = recognizer.recognize(drawing.handDrawn(using: &random)) {
                #expect((0...1).contains(confidence))
                if id == expected { hits += 1 } else { wrong += 1 }
            }
        }
        #expect(hits >= 92, "\(drawing) hits \(hits)")
        #expect(wrong == 0, "\(drawing) wrong \(wrong)")
    }

    @Test func rejectsScribbles() {
        let recognizer = StrokeRecognizer(shapes: taught(Drawing.allCases), surface: .builtIn)
        var random = SeededGenerator(seed: 5)
        var matched = 0
        for index in 0..<600 {
            let stroke = index.isMultiple(of: 2) ? Drawing.scribble(using: &random) : Drawing.wander(using: &random)
            if case .match = recognizer.recognize(stroke) { matched += 1 }
        }
        #expect(matched <= 12, "matched \(matched) of 600")
    }

    @Test func directionMatters() {
        let recognizer = StrokeRecognizer(shapes: taught([.up]), surface: .builtIn)
        var random = SeededGenerator(seed: 3)
        #expect(recognizer.recognize(Drawing.right.stroke(using: &random)) == .none)
        #expect(recognizer.recognize(Drawing.down.stroke(using: &random)) == .none)
        #expect(recognizer.recognize(Drawing.up.stroke(rotation: 45, using: &random)) == .none)
        guard case .match = recognizer.recognize(Drawing.up.stroke(rotation: 10, using: &random)) else {
            Issue.record("a slightly tilted swipe should match")
            return
        }
    }

    @Test func aLineStaysALineHoweverStraight() {
        let recognizer = StrokeRecognizer(shapes: taught([.circle, .zed, .square]), surface: .builtIn)
        let line = Stroke(points: (0...20).map { PadPoint(x: 0.3 + Double($0) * 0.02, y: 0.5) })
        #expect(recognizer.recognize(line) == .none)
    }

    @Test func comparesPhysicalShapeOnEveryPadSize() {
        let recognizer = StrokeRecognizer(shapes: taught([.circle, .square]), surface: .builtIn)
        var random = SeededGenerator(seed: 8)
        let oval = Drawing.circle.stroke(size: 25, stretch: 2.5, using: &random)
        #expect(recognizer.recognize(oval) == .none)
    }

    @Test func twoNearlyEqualShapesAreAmbiguous() {
        let shapes = taught([.circle, .circle, .zed])
        let recognizer = StrokeRecognizer(shapes: shapes, surface: .builtIn)
        var random = SeededGenerator(seed: 9)
        let results = (0..<50).map { _ in recognizer.recognize(Drawing.circle.handDrawn(using: &random)) }
        #expect(results.filter { $0 == .ambiguous }.count >= 45)
    }

    @Test func aClosedShapeMayStartALittleElsewhere() {
        let recognizer = StrokeRecognizer(shapes: taught([.circle]), surface: .builtIn)
        let circle = Stroke(points: (0...80).map { index in
            let angle = Double(index) / 80 * 2 * .pi + 0.6
            return PadPoint(x: 0.5 + 15 * sin(angle) / 130, y: 0.5 + 15 * cos(angle) / 80)
        })
        guard case .match = recognizer.recognize(circle) else { Issue.record("no match"); return }
    }

    @Test func degenerateInputIsNeverAMatch() {
        let point = PadPoint(x: 0.5, y: 0.5)
        let strokes = [
            Stroke(points: []), Stroke(points: [point]), Stroke(points: Array(repeating: point, count: 40)),
            Stroke(points: [point, PadPoint(x: .nan, y: 0.2), PadPoint(x: 0.9, y: 0.9)]),
            Stroke(points: [point, PadPoint(x: 0.51, y: 0.5)]),
        ]
        var shapes = taught([.circle, .right])
        shapes += strokes.map { ShapeBinding(name: "broken", samples: [$0], action: .none) }
        let recognizer = StrokeRecognizer(shapes: shapes, surface: .builtIn)
        for stroke in strokes {
            #expect(recognizer.recognize(stroke) == .none)
            #expect(!StrokeRecognizer.isUsable(stroke, surface: .builtIn))
        }
        #expect(StrokeRecognizer(shapes: [], surface: .builtIn).recognize(strokes[4]) == .none)
    }

    @Test func everyNormalDrawingIsUsable() {
        var random = SeededGenerator(seed: 12)
        for drawing in Drawing.allCases {
            #expect(StrokeRecognizer.isUsable(drawing.handDrawn(using: &random), surface: .builtIn))
        }
    }

    @Test func conflictFindsTheShapeThatIsTooClose() {
        let shapes = taught([.zed, .circle, .tick, .up])
        var random = SeededGenerator(seed: 21)
        for drawing in [Drawing.zed, .circle, .tick, .up] {
            let samples = (0..<3).map { _ in drawing.handDrawn(using: &random) }
            #expect(StrokeRecognizer.conflict(for: samples, among: shapes, surface: .builtIn)?.name == drawing.rawValue)
        }
        for drawing in [Drawing.right, .spiral, .corner, .triangle, .square, .wave] {
            let samples = (0..<3).map { _ in drawing.handDrawn(using: &random) }
            #expect(StrokeRecognizer.conflict(for: samples, among: shapes, surface: .builtIn) == nil, "\(drawing)")
        }
    }

    @Test func fortyShapesTakeWellUnderFiveMilliseconds() {
        var random = SeededGenerator(seed: 31)
        let shapes = (0..<40).map { Drawing.allCases[$0 % Drawing.allCases.count].binding(using: &random) }
        let recognizer = StrokeRecognizer(shapes: shapes, surface: .builtIn)
        let strokes = (0..<40).map { _ in Drawing.circle.handDrawn(using: &random) }
        var timings: [Duration] = []
        for stroke in strokes {
            timings.append(ContinuousClock().measure { _ = recognizer.recognize(stroke) })
        }
        let median = timings.sorted()[timings.count / 2]
        #expect(median < .milliseconds(5), "median \(median)")
    }
}

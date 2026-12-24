import Foundation
import Testing
@testable import TrackdeckCore

private struct Finger {
    var engine: GestureEngine
    var time = 10.0
    var events: [PadEvent] = []

    init(
        left: SliderFunction? = .volume, right: SliderFunction? = nil, bottom: SliderFunction? = .volume,
        buttons: Int = 3, canvas: Bool = true, sensitivity: Double = 1, surface: PadSurface = .builtIn
    ) {
        let layout = PadLayout(
            name: "Test", left: left, right: right, bottom: bottom,
            buttons: (0..<buttons).map { _ in PadButton(action: .system(.playPause)) }, isCanvasEnabled: canvas
        )
        engine = GestureEngine(layout: layout, surface: surface, sensitivity: sensitivity)
        lift()
    }

    @discardableResult mutating func put(_ x: Double, _ y: Double, id: Int = 1) -> [PadEvent] {
        send([Touch(id: id, position: PadPoint(x: x, y: y))])
    }

    @discardableResult mutating func putTwo() -> [PadEvent] {
        send([
            Touch(id: 1, position: PadPoint(x: 0.5, y: 0.5)),
            Touch(id: 2, position: PadPoint(x: 0.6, y: 0.5)),
        ])
    }

    @discardableResult mutating func lift() -> [PadEvent] { send([]) }

    @discardableResult mutating func send(_ touches: [Touch]) -> [PadEvent] {
        time += 0.008
        let new = engine.handle(TouchFrame(time: time, touches: touches))
        events += new
        return new
    }

    var steps: Int {
        events.reduce(0) { sum, event in
            if case .sliderStepped(_, let steps) = event { return sum + steps }
            return sum
        }
    }
}

@Suite struct SliderGestureTests {
    @Test func halfTheEdgeIsHalfTheDetents() {
        var finger = Finger()
        finger.put(0.05, 0.25)
        for step in 1...50 { finger.put(0.05, 0.25 + Double(step) * 0.01) }
        #expect(finger.steps == 8)
    }

    @Test func downIsNegative() {
        var finger = Finger()
        finger.put(0.05, 0.75)
        for step in 1...50 { finger.put(0.05, 0.75 - Double(step) * 0.01) }
        #expect(finger.steps == -8)
    }

    @Test func aFastFlickGivesOneEventWithSeveralSteps() {
        var finger = Finger()
        #expect(finger.put(0.05, 0.25) == [.sliderBegan(.left, position: 0.25)])
        #expect(finger.put(0.05, 0.75) == [.sliderMoved(.left, position: 0.75), .sliderStepped(.left, steps: 8)])
        #expect(finger.lift() == [.ended])
    }

    @Test func aRestingFingerDoesNotJitterBetweenSteps() {
        var finger = Finger()
        finger.put(0.05, 0.25)
        finger.put(0.05, 0.3126)
        #expect(finger.steps == 1)
        finger.events = []
        for index in 0..<200 { finger.put(0.05, index.isMultiple(of: 2) ? 0.306 : 0.319) }
        #expect(!finger.events.contains { if case .sliderStepped = $0 { true } else { false } })
    }

    @Test func goingBackUndoesTheSteps() {
        var finger = Finger()
        finger.put(0.05, 0.25)
        for step in 1...50 { finger.put(0.05, 0.25 + Double(step) * 0.01) }
        for step in 1...50 { finger.put(0.05, 0.75 - Double(step) * 0.01) }
        #expect(abs(finger.steps) <= 1)
    }

    @Test func sameFingerTravelGivesTheSameStepsOnABiggerPad() {
        var small = Finger()
        small.put(0.05, 0.1)
        small.put(0.05, 0.1 + 41.0 / 80)
        var big = Finger(surface: PadSurface(width: 160, height: 115))
        big.put(0.05, 0.1)
        big.put(0.05, 0.1 + 41.0 / 115)
        #expect(small.steps == 8)
        #expect(big.steps == 8)
    }

    @Test func sensitivityMultipliesSteps() {
        var finger = Finger(sensitivity: 2)
        finger.put(0.05, 0.25)
        finger.put(0.05, 0.75)
        #expect(finger.steps == 16)
    }

    @Test(arguments: [0, -1, Double.nan, .infinity])
    func brokenSensitivityStillWorks(_ sensitivity: Double) {
        var finger = Finger(sensitivity: sensitivity)
        finger.put(0.05, 0.1)
        finger.put(0.05, 0.9)
        #expect((1...100).contains(finger.steps))
    }

    @Test func theBottomSliderRunsLeftToRightAcrossItsOwnFrame() {
        var finger = Finger()
        #expect(finger.put(0.5, 0.05) == [.sliderBegan(.bottom, position: 0.5)])
        finger.put(0.8, 0.05)
        #expect(finger.steps > 0)
    }

    @Test func theLandingZoneOwnsTheFingerUntilLift() {
        var finger = Finger()
        finger.put(0.05, 0.25)
        finger.put(0.5, 0.95)
        #expect(finger.steps > 0)
        #expect(finger.lift() == [.ended])
        #expect(!finger.events.contains(.buttonFired(1)))
    }
}

@Suite struct ButtonGestureTests {
    @Test func firesOnlyOnLift() {
        var finger = Finger()
        #expect(finger.put(0.5, 0.95) == [.buttonHovered(1)])
        #expect(finger.put(0.5, 0.95) == [])
        #expect(finger.lift() == [.buttonFired(1), .ended])
    }

    @Test func firesTheButtonUnderTheFingerAtLift() {
        var finger = Finger()
        finger.put(0.5, 0.95)
        #expect(finger.put(0.8, 0.95) == [.buttonHovered(2)])
        #expect(finger.lift() == [.buttonFired(2), .ended])
    }

    @Test func slidingOutOfTheRowCancelsForGood() {
        var finger = Finger()
        finger.put(0.5, 0.95)
        #expect(finger.put(0.5, 0.5) == [.ended])
        #expect(finger.put(0.5, 0.95) == [])
        #expect(finger.engine.ownsPointer)
        #expect(finger.lift() == [])
    }

    @Test func aTinyRollOverTheRowBorderStillFires() {
        var finger = Finger()
        finger.put(0.5, 0.77)
        finger.put(0.5, 0.75)
        #expect(finger.lift() == [.buttonFired(1), .ended])
    }
}

@Suite struct CanvasGestureTests {
    @Test func aStrokeStartsAfterRealMovementAndIncludesItsStart() {
        var finger = Finger()
        #expect(finger.put(0.5, 0.5) == [])
        #expect(finger.put(0.51, 0.5) == [])
        let events = finger.put(0.54, 0.5)
        #expect(events.first == .strokeBegan)
        guard case .strokeMoved(let points) = events.last else { Issue.record("no stroke"); return }
        #expect(points.first == PadPoint(x: 0.5, y: 0.5))
        #expect(points.last == PadPoint(x: 0.54, y: 0.5))
    }

    @Test func everyMoveCarriesTheWholeStrokeSoFar() {
        var finger = Finger()
        finger.put(0.3, 0.5)
        finger.put(0.4, 0.5)
        #expect(finger.put(0.5, 0.5) == [.strokeMoved([
            PadPoint(x: 0.3, y: 0.5), PadPoint(x: 0.4, y: 0.5), PadPoint(x: 0.5, y: 0.5),
        ])])
    }

    @Test func aStrokeMayLeaveTheCanvas() {
        var finger = Finger()
        finger.put(0.5, 0.5)
        finger.put(0.5, 0.7)
        finger.put(0.5, 0.98)
        let events = finger.lift()
        #expect(events == [
            .strokeEnded(Stroke(points: [PadPoint(x: 0.5, y: 0.5), PadPoint(x: 0.5, y: 0.7), PadPoint(x: 0.5, y: 0.98)])),
            .ended,
        ])
    }

    @Test func aTapInTheCanvasIsAnOrdinaryClick() {
        var finger = Finger()
        finger.put(0.5, 0.5)
        finger.put(0.505, 0.5)
        #expect(!finger.engine.shouldSwallowClick(at: finger.time))
        finger.lift()
        #expect(finger.events.isEmpty)
        #expect(!finger.engine.shouldSwallowClick(at: finger.time + 0.05))
    }

    @Test func endlessDrawingKeepsMemoryBoundedAndBothEnds() {
        var finger = Finger()
        finger.put(0.5, 0.5)
        var last = PadPoint(x: 0, y: 0)
        for index in 0..<20_000 {
            let angle = Double(index) * 0.05
            last = PadPoint(x: 0.5 + 0.3 * sin(angle), y: 0.5 + 0.2 * cos(angle * 1.1))
            finger.engine.handle(TouchFrame(time: 20, touches: [Touch(id: 1, position: last)])).forEach { event in
                if case .strokeMoved(let points) = event { #expect(points.count <= 512) }
            }
        }
        guard case .strokeEnded(let stroke) = finger.lift().first else { Issue.record("no stroke"); return }
        #expect(stroke.points.count <= 512)
        #expect(stroke.points.count > 100)
        #expect(stroke.points.first == PadPoint(x: 0.5, y: 0.5))
        #expect(stroke.points.last == last)
    }
}

@Suite struct TouchOwnershipTests {
    @Test func aFingerAlreadyDownIsIgnoredUntilItLifts() {
        let layout = PadLayout(name: "Test", left: .volume)
        var engine = GestureEngine(layout: layout, surface: .builtIn, sensitivity: 1)
        let resting = [Touch(id: 4, position: PadPoint(x: 0.05, y: 0.2))]
        #expect(engine.handle(TouchFrame(time: 1, touches: resting)) == [])
        #expect(engine.handle(TouchFrame(time: 2, touches: [Touch(id: 4, position: PadPoint(x: 0.05, y: 0.8))])) == [])
        #expect(!engine.ownsPointer)
        #expect(engine.handle(TouchFrame(time: 3, touches: [])) == [])
        #expect(engine.handle(TouchFrame(time: 4, touches: resting)) == [.sliderBegan(.left, position: 0.2)])
    }

    @Test func aSecondFingerCancelsUntilAllLift() {
        var finger = Finger()
        finger.put(0.05, 0.5)
        #expect(finger.putTwo() == [.ended])
        #expect(!finger.engine.ownsPointer)
        #expect(finger.put(0.05, 0.9) == [])
        #expect(finger.lift() == [])
        #expect(finger.put(0.05, 0.5) == [.sliderBegan(.left, position: 0.5)])
    }

    @Test func aSecondFingerDuringAStrokeRecognisesNothing() {
        var finger = Finger()
        finger.put(0.3, 0.5)
        finger.put(0.5, 0.5)
        #expect(finger.putTwo() == [.ended])
        #expect(finger.lift() == [])
    }

    @Test func twoFingersTogetherAreNeverOwned() {
        var finger = Finger()
        #expect(finger.putTwo() == [])
        #expect(!finger.engine.ownsPointer)
    }

    @Test func partsTurnedOffStayWithTheSystem() {
        var finger = Finger(left: nil, bottom: nil, buttons: 0, canvas: false)
        for (x, y) in [(0.05, 0.5), (0.5, 0.05), (0.5, 0.95), (0.5, 0.5)] {
            finger.put(x, y)
            #expect(!finger.engine.ownsPointer)
            #expect(!finger.engine.shouldSwallowClick(at: finger.time))
            finger.put(0.6, 0.6)
            finger.lift()
        }
        #expect(finger.events.isEmpty)
    }

    @Test func clicksAreSwallowedOnAnOwnedTouchAndJustAfter() {
        var finger = Finger()
        #expect(!finger.engine.shouldSwallowClick(at: finger.time))
        finger.put(0.5, 0.95)
        #expect(finger.engine.ownsPointer)
        #expect(finger.engine.shouldSwallowClick(at: finger.time))
        finger.lift()
        #expect(!finger.engine.ownsPointer)
        #expect(finger.engine.shouldSwallowClick(at: finger.time + 0.2))
        #expect(!finger.engine.shouldSwallowClick(at: finger.time + 1.5))
    }

    @Test func aSecondFingerOnAnOwnedTouchKeepsClicksSwallowedUntilAllLift() {
        var finger = Finger()
        finger.put(0.5, 0.95)
        finger.putTwo()
        #expect(finger.engine.shouldSwallowClick(at: finger.time + 2))
        finger.put(0.5, 0.95)
        #expect(finger.engine.shouldSwallowClick(at: finger.time + 2))
        finger.lift()
        #expect(finger.engine.shouldSwallowClick(at: finger.time + 0.2))
        #expect(!finger.engine.shouldSwallowClick(at: finger.time + 1.5))
    }

    @Test func aTwoFingerTapOnTheCanvasStaysASecondaryClick() {
        var finger = Finger()
        finger.put(0.5, 0.5)
        finger.putTwo()
        #expect(!finger.engine.shouldSwallowClick(at: finger.time))
        finger.lift()
        #expect(!finger.engine.shouldSwallowClick(at: finger.time + 0.05))
    }

    @Test func cancellingNeverSwallowsClicksForGood() {
        var finger = Finger()
        finger.put(0.5, 0.95)
        finger.putTwo()
        _ = finger.engine.cancel()
        #expect(finger.engine.shouldSwallowClick(at: finger.time + 0.2))
        #expect(!finger.engine.shouldSwallowClick(at: finger.time + 1.5))
    }

    @Test func aStrokeSwallowsItsClick() {
        var finger = Finger()
        finger.put(0.3, 0.5)
        finger.put(0.5, 0.5)
        #expect(finger.engine.ownsPointer)
        #expect(finger.engine.shouldSwallowClick(at: finger.time))
    }

    @Test func cancelEndsTheGestureAndWaitsForLift() {
        var finger = Finger()
        finger.put(0.05, 0.5)
        #expect(finger.engine.cancel() == [.ended])
        #expect(!finger.engine.ownsPointer)
        #expect(finger.engine.cancel() == [])
        #expect(finger.put(0.05, 0.9) == [])
        #expect(finger.engine.shouldSwallowClick(at: finger.time))
        finger.lift()
        #expect(finger.put(0.05, 0.5) == [.sliderBegan(.left, position: 0.5)])
    }

    @Test func aNewFingerInTheVeryNextFrameIsANewTouch() {
        var finger = Finger()
        finger.put(0.5, 0.95, id: 1)
        #expect(finger.put(0.05, 0.5, id: 2) == [.buttonFired(1), .ended, .sliderBegan(.left, position: 0.5)])
    }

    @Test func positionsThatAreNotNumbersAreSkipped() {
        var finger = Finger()
        finger.put(0.05, 0.25)
        #expect(finger.put(0.05, .nan) == [])
        finger.put(0.05, 0.75)
        #expect(finger.steps == 8)
    }
}

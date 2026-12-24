import CoreGraphics
import Foundation
import Testing
@testable import TrackdeckCore

@Suite struct ZoneMapTests {
    let full = PadLayout(
        name: "Full", left: .brightness, right: .volume, bottom: .scroll,
        buttons: [PadButton(action: .none), PadButton(action: .none), PadButton(action: .none)]
    )

    @Test func everyPartOfAFullPadBelongsToItsZone() {
        let map = ZoneMap(layout: full)
        #expect(map.zone(at: PadPoint(x: 0.02, y: 0.5)) == .slider(.left))
        #expect(map.zone(at: PadPoint(x: 0.98, y: 0.5)) == .slider(.right))
        #expect(map.zone(at: PadPoint(x: 0.5, y: 0.03)) == .slider(.bottom))
        #expect(map.zone(at: PadPoint(x: 0.2, y: 0.95)) == .button(0))
        #expect(map.zone(at: PadPoint(x: 0.5, y: 0.95)) == .button(1))
        #expect(map.zone(at: PadPoint(x: 0.8, y: 0.95)) == .button(2))
        #expect(map.zone(at: PadPoint(x: 0.5, y: 0.5)) == .canvas)
    }

    @Test func thePadCornersAreCovered() {
        let map = ZoneMap(layout: full)
        #expect(map.zone(at: PadPoint(x: 0, y: 0)) == .slider(.left))
        #expect(map.zone(at: PadPoint(x: 1, y: 1)) == .slider(.right))
    }

    @Test func partsTurnedOffAreGivenBack() {
        let map = ZoneMap(layout: PadLayout(name: "Off", isCanvasEnabled: false))
        for x in [0.01, 0.5, 0.99] {
            for y in [0.01, 0.5, 0.99] {
                #expect(map.zone(at: PadPoint(x: x, y: y)) == nil)
            }
        }
        #expect(map.sliderFrame(.left) == nil)
        #expect(map.buttonFrames().isEmpty)
    }

    @Test func weightChangesWidthWithThreeButtonsOrFewer() {
        var layout = full
        layout.buttons[1].weight = 2
        let frames = ZoneMap(layout: layout).buttonFrames()
        #expect(abs(frames[1].width - 2 * frames[0].width) < 1e-9)
        #expect(abs(frames[2].maxX - (1 - ZoneMap.sliderWidth)) < 1e-9)
    }

    @Test func weightIsIgnoredWithFourButtons() {
        var layout = full
        layout.buttons.append(PadButton(action: .none, weight: 5))
        let frames = ZoneMap(layout: layout).buttonFrames()
        #expect(frames.count == 4)
        #expect(abs(frames[3].width - frames[0].width) < 1e-9)
    }

    @Test func brokenWeightsStillGiveUsableButtons() {
        var layout = full
        layout.buttons[0].weight = -3
        layout.buttons[1].weight = .nan
        let frames = ZoneMap(layout: layout).buttonFrames()
        #expect(frames.allSatisfy { $0.width > 0.01 && $0.width < 1 })
    }

    @Test func neverMoreThanTheMaximumNumberOfButtons() {
        var layout = full
        layout.buttons = (0..<12).map { _ in PadButton(action: .none) }
        #expect(ZoneMap(layout: layout).buttonFrames().count == 8)
    }
}

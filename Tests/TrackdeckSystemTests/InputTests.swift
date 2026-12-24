import CoreGraphics
import Foundation
import TrackdeckCore
import Testing
@testable import TrackdeckSystem

private func flags(_ raw: UInt64, _ group: CGEventFlags...) -> CGEventFlags {
    CGEventFlags(rawValue: raw).union(CGEventFlags(group))
}

@Suite struct ModifierDecoderTests {
    @Test(arguments: [
        (0x1, CGEventFlags.maskControl, ActivationKey.leftControl), (0x2000, .maskControl, .rightControl),
        (0x2, .maskShift, .leftShift), (0x4, .maskShift, .rightShift),
        (0x8, .maskCommand, .leftCommand), (0x10, .maskCommand, .rightCommand),
        (0x20, .maskAlternate, .leftOption), (0x40, .maskAlternate, .rightOption),
    ] as [(UInt64, CGEventFlags, ActivationKey)])
    func tellsTheSidesApart(_ bit: UInt64, _ group: CGEventFlags, _ key: ActivationKey) {
        var decoder = ModifierDecoder()
        #expect(decoder.update(flags: flags(bit, group), keyCode: 0) == [key])
        #expect(decoder.update(flags: flags(bit, group), keyCode: 57) == nil)
        #expect(decoder.update(flags: [], keyCode: 0) == [])
    }

    @Test func releasingOneOfTwoSidesKeepsTheOther() {
        var decoder = ModifierDecoder()
        #expect(decoder.update(flags: flags(0x18, .maskCommand), keyCode: 54) == [.leftCommand, .rightCommand])
        #expect(decoder.update(flags: flags(0x8, .maskCommand), keyCode: 54) == [.leftCommand])
    }

    @Test func fallsBackToKeyCodesWithoutSideBits() {
        var decoder = ModifierDecoder()
        #expect(decoder.update(flags: .maskCommand, keyCode: 54) == [.rightCommand])
        #expect(decoder.update(flags: .maskCommand, keyCode: 55) == [.leftCommand, .rightCommand])
        #expect(decoder.update(flags: .maskCommand, keyCode: 54) == [.leftCommand])
        #expect(decoder.update(flags: [], keyCode: 55) == [])
    }

    @Test func functionNeedsItsOwnKeyCode() {
        var decoder = ModifierDecoder()
        #expect(decoder.update(flags: .maskSecondaryFn, keyCode: 123) == nil)
        #expect(decoder.update(flags: .maskSecondaryFn, keyCode: 63) == [.function])
        #expect(decoder.update(flags: flags(0x10, .maskCommand, .maskSecondaryFn), keyCode: 54) == [.function, .rightCommand])
        #expect(decoder.update(flags: [], keyCode: 63) == [])
    }

    @Test func missedReleasesAreRecovered() {
        var decoder = ModifierDecoder()
        _ = decoder.update(flags: flags(0x10, .maskCommand), keyCode: 54)
        #expect(decoder.dropReleased(flags: .maskCommand) { $0 == 54 } == nil)
        #expect(decoder.dropReleased(flags: []) { _ in true } == [])
        #expect(decoder.reset() == nil)
    }

    @Test func aMissedReleaseIsRecoveredWhileTheOtherSideIsHeld() {
        var decoder = ModifierDecoder()
        _ = decoder.update(flags: flags(0x18, .maskCommand), keyCode: 54)
        #expect(decoder.dropReleased(flags: .maskCommand) { $0 == 55 } == [.leftCommand])
    }
}

@Suite struct ClickCleaningTests {
    @Test func hyperLeavesAPlainClick() {
        let held = flags(0x1 | 0x20 | 0x8, .maskControl, .maskAlternate, .maskCommand)
        #expect(ModifierDecoder.removing([.leftControl, .leftOption, .leftCommand], from: held) == [])
    }

    @Test func otherModifiersStay() {
        let held = flags(0x10 | 0x2, .maskCommand, .maskShift)
        #expect(ModifierDecoder.removing([.rightCommand], from: held) == flags(0x2, .maskShift))
        #expect(ModifierDecoder.removing([.rightCommand], from: flags(0x18, .maskCommand)) == flags(0x8, .maskCommand))
    }
}

@Suite struct ClickPairingTests {
    @Test func aSwallowedPressSwallowsItsRelease() {
        var pairing = ClickPairing()
        #expect(pairing.shouldSwallow(.down, button: 0) { true })
        #expect(pairing.shouldSwallow(.up, button: 0) { false })
        #expect(!pairing.shouldSwallow(.up, button: 0) { true })
    }

    @Test func aDeliveredPressDeliversItsRelease() {
        var pairing = ClickPairing()
        #expect(!pairing.shouldSwallow(.down, button: 0) { false })
        #expect(!pairing.shouldSwallow(.up, button: 0) { true })
    }

    @Test func buttonsArePairedSeparately() {
        var pairing = ClickPairing()
        #expect(pairing.shouldSwallow(.down, button: 0) { true })
        #expect(!pairing.shouldSwallow(.down, button: 1) { false })
        #expect(!pairing.shouldSwallow(.up, button: 1) { true })
        #expect(pairing.shouldSwallow(.up, button: 0) { false })
    }
}

private final class FakePointer: @unchecked Sendable {
    private let lock = NSLock()
    private var state = (now: 100.0, touch: -Double.infinity, isFree: true, warps: [CGPoint]())

    var now: Double {
        get { lock.withLock { state.now } }
        set { lock.withLock { state.now = newValue } }
    }
    var touch: Double {
        get { lock.withLock { state.touch } }
        set { lock.withLock { state.touch = newValue } }
    }
    var isFree: Bool { lock.withLock { state.isFree } }
    var warps: [CGPoint] { lock.withLock { state.warps } }

    var device: PointerDevice {
        PointerDevice(
            associate: { value in self.lock.withLock { self.state.isFree = value } },
            warp: { point in self.lock.withLock { self.state.warps.append(point) } },
            location: { CGPoint(x: 10, y: 20) },
            now: { self.now },
            lastTouch: { self.touch }
        )
    }
}

@Suite struct PointerHoldTests {
    @Test func holdsAndReleases() {
        let fake = FakePointer()
        let hold = PointerHold(device: fake.device)
        hold.hold()
        #expect(hold.isHeld && !fake.isFree)
        hold.release()
        #expect(!hold.isHeld && fake.isFree)
    }

    @Test func anAbandonedHoldIsReleased() {
        let fake = FakePointer()
        let hold = PointerHold(device: fake.device)
        hold.hold()
        fake.now += PointerHold.timeout + 0.1
        hold.releaseIfAbandoned()
        #expect(!hold.isHeld && fake.isFree)
    }

    @Test func theWatchdogRunsByItself() async throws {
        let fake = FakePointer()
        let hold = PointerHold(device: fake.device)
        hold.hold()
        fake.now += 5
        try await Task.sleep(for: .milliseconds(900))
        #expect(fake.isFree)
    }

    @Test func renewalsAndTouchesKeepTheHold() {
        let fake = FakePointer()
        let hold = PointerHold(device: fake.device)
        hold.hold()
        fake.now += 0.9
        hold.hold()
        fake.now += 0.9
        hold.releaseIfAbandoned()
        #expect(hold.isHeld)
        fake.touch = fake.now
        fake.now += 0.9
        hold.releaseIfAbandoned()
        #expect(hold.isHeld)
    }

    @Test func driftIsWarpedBackOnlyWhileHeld() {
        let fake = FakePointer()
        let hold = PointerHold(device: fake.device)
        hold.correct(CGPoint(x: 90, y: 90))
        hold.hold()
        hold.correct(CGPoint(x: 10.5, y: 20))
        #expect(fake.warps.isEmpty)
        hold.correct(CGPoint(x: 14, y: 20))
        #expect(fake.warps == [CGPoint(x: 10, y: 20)])
    }

    @Test func forgettingTheHoldFreesThePointer() {
        let fake = FakePointer()
        var hold: PointerHold? = PointerHold(device: fake.device)
        hold?.hold()
        hold = nil
        #expect(fake.isFree)
    }
}

@MainActor @Suite struct InputMonitorTests {
    @Test func thePointerCannotBeHeldWithoutARunningTap() {
        let monitor = InputMonitor()
        monitor.isPointerHeld = true
        #expect(!monitor.isPointerHeld)
        monitor.stop()
    }

    @Test(.enabled(if: !CGPreflightPostEventAccess())) func startReportsMissingPermission() {
        #expect(!InputMonitor().start())
    }
}

import Foundation
import TrackdeckCore
import Testing
@testable import TrackdeckSystem

private func frame(_ device: Int, _ time: Double, _ contacts: Contact...) -> DeviceFrame {
    DeviceFrame(device: device, time: time, contacts: contacts)
}

private func finger(_ id: Int = 1, x: Double = 0.5, y: Double = 0.5, landing: Bool = false) -> Contact {
    Contact(identifier: id, position: PadPoint(x: x, y: y), isLanding: landing)
}

@Suite struct FrameMailboxTests {
    @Test func keepsOrderAndSchedulesOneDrain() {
        let mailbox = FrameMailbox()
        mailbox.open()
        #expect(mailbox.post(frame(1, 1, finger())))
        #expect(!mailbox.post(frame(1, 2)))
        #expect(mailbox.drain().map(\.time) == [1, 2])
        #expect(mailbox.post(frame(1, 3)))
    }

    @Test func mergesMovesWhenBehindButNeverLosesALift() {
        let mailbox = FrameMailbox()
        mailbox.open()
        for time in 0..<100 { _ = mailbox.post(frame(1, Double(time), finger())) }
        _ = mailbox.post(frame(1, 100))
        for time in 101..<200 { _ = mailbox.post(frame(1, Double(time), finger())) }
        let drained = mailbox.drain()
        #expect(drained.count == FrameMailbox.backlogLimit + 2)
        #expect(drained.filter { $0.contacts.isEmpty }.map(\.time) == [100])
        #expect(drained.last?.time == 199)
    }

    @Test func mergingKeepsTheLandingMark() {
        let mailbox = FrameMailbox()
        mailbox.open()
        for time in 0..<8 { _ = mailbox.post(frame(1, Double(time))) }
        _ = mailbox.post(frame(1, 8, finger(landing: true)))
        _ = mailbox.post(frame(1, 9, finger(x: 0.6)))
        #expect(mailbox.drain().last?.contacts == [finger(x: 0.6, landing: true)])
    }

    @Test func closedMailboxAcceptsNothing() {
        let mailbox = FrameMailbox()
        #expect(!mailbox.post(frame(1, 1)))
        mailbox.open()
        _ = mailbox.post(frame(1, 1))
        mailbox.close()
        #expect(mailbox.drain().isEmpty)
    }
}

@Suite struct DeviceArbiterTests {
    @Test func aNewTouchIsPrecededByAnEmptyFrame() {
        var arbiter = DeviceArbiter()
        let frames = arbiter.accept(frame(1, 1, finger(landing: true)))
        #expect(frames.map(\.touches.count) == [0, 1])
    }

    @Test func hoveringBeforeTheTouchPrimesOnce() {
        var arbiter = DeviceArbiter()
        #expect(arbiter.accept(frame(1, 1)).map(\.touches.count) == [0])
        #expect(arbiter.accept(frame(1, 2)).isEmpty)
        #expect(arbiter.accept(frame(1, 3, finger())).map(\.touches.count) == [1])
        #expect(arbiter.accept(frame(1, 4)).map(\.touches.count) == [0])
    }

    @Test func aRestingFingerIsSentAsItIs() {
        var arbiter = DeviceArbiter()
        #expect(arbiter.accept(frame(1, 1, finger())).map(\.touches.count) == [1])
    }

    @Test func aRestingFingerOnTheOtherDeviceIsNotMistakenForANewOne() {
        var arbiter = DeviceArbiter()
        _ = arbiter.accept(frame(1, 1))
        #expect(arbiter.accept(frame(2, 2, finger())).isEmpty)
        #expect(arbiter.accept(frame(1, 3, finger(landing: true))).map(\.touches.count) == [0, 1])
        #expect(arbiter.accept(frame(2, 4, finger())).isEmpty)
        #expect(arbiter.accept(frame(1, 5)).count == 1)
        #expect(arbiter.accept(frame(2, 6, finger())).isEmpty)
        #expect(arbiter.accept(frame(2, 7)).isEmpty)
        #expect(arbiter.accept(frame(2, 8, finger(landing: true))).map(\.touches.count) == [0, 1])
    }

    @Test func theFirstDeviceKeepsTheGestureAndIDsNeverCollide() {
        var arbiter = DeviceArbiter()
        let first = arbiter.accept(frame(1, 1, finger(landing: true))).last?.touches.first?.id
        #expect(arbiter.accept(frame(2, 2, finger(landing: true))).isEmpty)
        #expect(arbiter.accept(frame(2, 3)).isEmpty)
        _ = arbiter.accept(frame(1, 4))
        let second = arbiter.accept(frame(2, 5, finger(landing: true))).last?.touches.first?.id
        #expect(first != nil && second != nil && first != second)
    }

    @Test func onlyAnOwnedTouchIsInterrupted() {
        var arbiter = DeviceArbiter()
        #expect(arbiter.interrupt() == false)
        _ = arbiter.accept(frame(1, 1, finger(landing: true)))
        #expect(arbiter.interrupt() == true)
        #expect(arbiter.interrupt() == false)
    }
}

@Suite struct TouchPipelineTests {
    private func events(_ script: [(Int, [RawContact])]) -> [PadEvent] {
        let relay = ContactRelay()
        let mailbox = FrameMailbox()
        mailbox.open()
        for slot in [1, 2] { relay.connect(slot: slot) { _ = mailbox.post($0) } }
        var arbiter = DeviceArbiter()
        let layout = PadLayout(name: "Test", buttons: [PadButton(action: .system(.copy))])
        var engine = GestureEngine(layout: layout, surface: .builtIn, sensitivity: 1)
        var events: [PadEvent] = []
        for (slot, contacts) in script {
            withRawContacts(contacts.isEmpty ? [RawContact(state: 7)] : contacts) {
                relay.receive(slot: slot, contacts: $0, count: contacts.isEmpty ? 0 : $1)
            }
            for frame in mailbox.drain().flatMap({ arbiter.accept($0) }) { events += engine.handle(frame) }
        }
        return events
    }

    private func button(_ state: Int32) -> RawContact { RawContact(state: state, x: 0.5, y: 0.97) }

    @Test func theFirstTouchAfterStartingFiresItsButton() {
        #expect(events([(1, [button(3)]), (1, [button(4)]), (1, [button(5)])]).contains(.buttonFired(0)))
    }

    @Test func hoveringFirstAlsoFires() {
        #expect(events([(1, [button(2)]), (1, [button(4)]), (1, [])]).contains(.buttonFired(0)))
    }

    @Test func aFingerAlreadyRestingFiresNothingUntilItLandsAgain() {
        #expect(events([(1, [button(4)]), (1, [button(4)]), (1, [])]).isEmpty)
        #expect(events([(1, [button(4)]), (1, []), (1, [button(3)]), (1, [])]).contains(.buttonFired(0)))
    }

    @Test func aFirstTouchOnTheSecondTrackpadFires() {
        #expect(events([(1, []), (2, [button(3)]), (2, [])]).contains(.buttonFired(0)))
        #expect(events([(1, []), (2, [button(4)]), (2, [])]).isEmpty)
    }

    @Test(arguments: [true, false]) func anInterruptionNeverFiresAndTheFingerThenRests(_ isTouching: Bool) {
        var arbiter = DeviceArbiter()
        let layout = PadLayout(name: "Test", buttons: [PadButton(action: .system(.copy))])
        var engine = GestureEngine(layout: layout, surface: .builtIn, sensitivity: 1)
        func send(_ device: Int, _ contacts: [Contact]) -> [PadEvent] {
            arbiter.accept(DeviceFrame(device: device, time: 1, contacts: contacts)).flatMap { engine.handle($0) }
        }
        let resting = finger(y: 0.97)
        let landing = finger(y: 0.97, landing: true)
        _ = send(1, isTouching ? [landing] : [])
        #expect(arbiter.interrupt() == isTouching)
        if isTouching { #expect(engine.cancel() == [.ended]) }
        #expect(send(2, [resting]).isEmpty)
        #expect(send(2, []).isEmpty)
        #expect(send(2, [landing]) == [.buttonHovered(0)])
        #expect(send(2, []) == [.buttonFired(0), .ended])
    }

    @Test func framesAfterDisconnectingAreIgnored() {
        let relay = ContactRelay()
        var received = 0
        relay.connect(slot: 1) { _ in received += 1 }
        relay.receive(slot: 1, contacts: nil, count: 0)
        #expect(relay.disconnect(slot: 1))
        #expect(!relay.disconnect(slot: 1))
        relay.receive(slot: 1, contacts: nil, count: 0)
        #expect(received == 1)
    }
}

@MainActor @Suite(.serialized) struct TouchSourceTests {
    @Test func hardwareReadingStartsAndStopsRepeatedly() throws {
        let source = MultitouchTouchSource()
        do { try source.start() } catch { return }
        let began = ContinuousClock.now
        defer { #expect(ContinuousClock.now - began < .seconds(4)) }
        for _ in 0..<20 {
            source.stop()
            source.stop()
            try source.start()
            try source.start()
        }
        source.stop()
    }

    @Test func scriptPlaysInOrderThenStops() async throws {
        let frames = (0..<4).map { TouchFrame(time: 5 + Double($0) / 100, touches: []) }
        let source = ScriptedTouchSource(frames: frames, loops: false)
        var times: [Double] = []
        source.onFrame = { frame, _ in times.append(frame.time) }
        try source.start()
        try await Task.sleep(for: .milliseconds(300))
        #expect(times.count == 4)
        #expect(times == times.sorted())
    }

    @Test func aStoppedScriptIsSilent() async throws {
        let source = ScriptedTouchSource(frames: [TouchFrame(time: 0, touches: []), TouchFrame(time: 0.05, touches: [])], loops: true)
        var count = 0
        source.onFrame = { _, _ in count += 1 }
        try source.start()
        source.stop()
        try await Task.sleep(for: .milliseconds(150))
        #expect(count == 0)
    }
}

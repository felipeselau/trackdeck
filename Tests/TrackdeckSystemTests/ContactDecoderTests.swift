import Foundation
import TrackdeckCore
import Testing
@testable import TrackdeckSystem

struct RawContact {
    var identifier: Int32 = 1
    var state: Int32 = 4
    var x: Float = 0.5
    var y: Float = 0.5
}

func withRawContacts<Result>(_ contacts: [RawContact], _ body: (UnsafeRawPointer, Int) -> Result) -> Result {
    var bytes = [UInt8](repeating: 0xFF, count: contacts.count * ContactDecoder.stride)
    return bytes.withUnsafeMutableBytes { buffer in
        for (index, contact) in contacts.enumerated() {
            let base = index * 96
            buffer.storeBytes(of: contact.identifier, toByteOffset: base + 16, as: Int32.self)
            buffer.storeBytes(of: contact.state, toByteOffset: base + 20, as: Int32.self)
            buffer.storeBytes(of: contact.x, toByteOffset: base + 32, as: Float.self)
            buffer.storeBytes(of: contact.y, toByteOffset: base + 36, as: Float.self)
        }
        return body(UnsafeRawPointer(buffer.baseAddress!), contacts.count)
    }
}

@Suite struct ContactDecoderTests {
    private func decode(_ contacts: [RawContact]) -> [Contact]? {
        withRawContacts(contacts) { ContactDecoder.decode($0, count: $1) }
    }

    @Test func readsEveryRecordAtItsOwnOffset() {
        let decoded = decode([RawContact(identifier: 3, x: 0.25, y: 0.75), RawContact(identifier: 7, state: 3, x: 1, y: 0)])
        #expect(decoded == [
            Contact(identifier: 3, position: PadPoint(x: 0.25, y: 0.75)),
            Contact(identifier: 7, position: PadPoint(x: 1, y: 0), isLanding: true),
        ])
    }

    @Test(arguments: [Int32(0), 1, 2, 5, 6, 7, 99, -1])
    func ignoresFingersThatAreNotTouching(_ state: Int32) {
        #expect(decode([RawContact(state: state)]) == [])
    }

    @Test(arguments: [Float.nan, .infinity, -.infinity, 3, -2])
    func dropsFramesWithImpossiblePositions(_ value: Float) {
        #expect(decode([RawContact(x: value)]) == nil)
        #expect(decode([RawContact(y: value)]) == nil)
    }

    @Test func clampsSlightOvershoot() {
        #expect(decode([RawContact(x: 1.02, y: -0.02)])?.first?.position == PadPoint(x: 1, y: 0))
    }

    @Test func dropsImpossibleCountsAndIdentifiers() {
        #expect(ContactDecoder.decode(nil, count: 0) == [])
        #expect(ContactDecoder.decode(nil, count: 2) == nil)
        #expect(ContactDecoder.decode(nil, count: -1) == nil)
        #expect(withRawContacts([RawContact()]) { base, _ in ContactDecoder.decode(base, count: 5000) } == nil)
        #expect(decode([RawContact(identifier: -4)]) == nil)
        #expect(decode([RawContact(identifier: 2), RawContact(identifier: 2)]) == nil)
    }
}

@Suite struct TrackpadFilterTests {
    @Test func convertsHardwareUnitsToMillimetres() {
        #expect(TrackpadFilter.surface(family: 110, width: 12194, height: 7408, isBuiltIn: true) == PadSurface(width: 121.94, height: 74.08))
    }

    @Test func rejectsMiceAndTouchBars() {
        #expect(TrackpadFilter.surface(family: 112, width: 9056, height: 5152, isBuiltIn: false) == nil)
        #expect(TrackpadFilter.surface(family: 5, width: 5152, height: 9056, isBuiltIn: false) == nil)
        #expect(TrackpadFilter.surface(family: 5, width: 27000, height: 800, isBuiltIn: true) == nil)
    }

    @Test func unknownSizeIsOnlyTrustedOnTheBuiltInTrackpad() {
        #expect(TrackpadFilter.surface(family: 0, width: 0, height: 0, isBuiltIn: true) == .builtIn)
        #expect(TrackpadFilter.surface(family: 0, width: 0, height: 0, isBuiltIn: false) == nil)
    }
}

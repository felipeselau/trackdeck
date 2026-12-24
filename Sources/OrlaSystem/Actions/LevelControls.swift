import AudioToolbox
import CoreGraphics
import Foundation

@MainActor
protocol LevelControl {
    func read() -> Double?
    func stored() -> Double?
    func write(_ value: Double)
}

extension LevelControl {
    func stored() -> Double? { read() }
}

@MainActor
struct AudioVolume: LevelControl {
    func read() -> Double? {
        guard let device = outputDevice() else { return nil }
        if isMuted(device) == true { return 0 }
        return volume(of: device)
    }

    func stored() -> Double? { outputDevice().flatMap(volume(of:)) }

    func write(_ value: Double) {
        guard let device = outputDevice() else { return }
        if value > 0, isMuted(device) == true { setMuted(false, on: device) }
        for address in volumeAddresses(of: device) {
            var address = address
            var level = Float32(value)
            AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<Float32>.size), &level)
        }
    }

    func toggleMute() {
        guard let device = outputDevice(), let muted = isMuted(device) else { return }
        setMuted(!muted, on: device)
    }

    private func outputDevice() -> AudioObjectID? {
        var address = Self.address(kAudioHardwarePropertyDefaultOutputDevice, scope: kAudioObjectPropertyScopeGlobal)
        var device = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device
        )
        return status == noErr && device != kAudioObjectUnknown ? device : nil
    }

    private func volume(of device: AudioObjectID) -> Double? {
        let levels = volumeAddresses(of: device).compactMap { address -> Double? in
            var address = address
            var level = Float32(0)
            var size = UInt32(MemoryLayout<Float32>.size)
            guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &level) == noErr, level.isFinite else { return nil }
            return Double(level)
        }
        return levels.max().map { min(max($0, 0), 1) }
    }

    private func volumeAddresses(of device: AudioObjectID) -> [AudioObjectPropertyAddress] {
        let main = Self.address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        if isSettable(main, on: device) { return [main] }
        return [1, 2].map { Self.address(kAudioDevicePropertyVolumeScalar, element: $0) }.filter { isSettable($0, on: device) }
    }

    private func isMuted(_ device: AudioObjectID) -> Bool? {
        var address = Self.address(kAudioDevicePropertyMute)
        guard isSettable(address, on: device) else { return nil }
        var muted = UInt32(0)
        var size = UInt32(MemoryLayout<UInt32>.size)
        guard AudioObjectGetPropertyData(device, &address, 0, nil, &size, &muted) == noErr else { return nil }
        return muted != 0
    }

    private func setMuted(_ isMuted: Bool, on device: AudioObjectID) {
        var address = Self.address(kAudioDevicePropertyMute)
        var value = UInt32(isMuted ? 1 : 0)
        AudioObjectSetPropertyData(device, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &value)
    }

    private func isSettable(_ address: AudioObjectPropertyAddress, on device: AudioObjectID) -> Bool {
        var address = address
        var settable = DarwinBoolean(false)
        guard AudioObjectHasProperty(device, &address) else { return false }
        return AudioObjectIsPropertySettable(device, &address, &settable) == noErr && settable.boolValue
    }

    private static func address(
        _ selector: AudioObjectPropertySelector, scope: AudioObjectPropertyScope = kAudioDevicePropertyScopeOutput,
        element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
    }
}

@MainActor
struct DisplayBrightness: LevelControl {
    private typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private typealias CanChange = @convention(c) (CGDirectDisplayID) -> Bool

    private let get: Get?
    private let set: Set?
    private let canChange: CanChange?

    init() {
        let image = DynamicImage(privateFramework: "DisplayServices")
        get = image?.function("DisplayServicesGetBrightness", as: Get.self)
        set = image?.function("DisplayServicesSetBrightness", as: Set.self)
        canChange = image?.function("DisplayServicesCanChangeBrightness", as: CanChange.self)
    }

    func read() -> Double? {
        guard let get, let display = display() else { return nil }
        var level = Float(0)
        guard get(display, &level) == 0, level.isFinite else { return nil }
        return Double(min(max(level, 0), 1))
    }

    func write(_ value: Double) {
        guard let set, let display = display() else { return }
        _ = set(display, Float(value))
    }

    private func display() -> CGDirectDisplayID? {
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard let canChange, CGGetActiveDisplayList(16, &displays, &count) == .success else { return nil }
        let adjustable = displays.prefix(Int(count)).filter { canChange($0) }
        return adjustable.first { CGDisplayIsBuiltin($0) != 0 } ?? adjustable.first
    }
}

@MainActor
struct KeyboardBacklight: LevelControl {
    private typealias CopyIDs = @convention(c) (AnyObject, Selector) -> Unmanaged<NSArray>?
    private typealias Get = @convention(c) (AnyObject, Selector, UInt64) -> Float
    private typealias Set = @convention(c) (AnyObject, Selector, Float, UInt64) -> Bool

    private static let copyIDs = NSSelectorFromString("copyKeyboardBacklightIDs")
    private static let get = NSSelectorFromString("brightnessForKeyboard:")
    private static let set = NSSelectorFromString("setBrightness:forKeyboard:")

    private let client: NSObject?

    init() {
        let image = DynamicImage(privateFramework: "CoreBrightness")
        let type = image == nil ? nil : NSClassFromString("KeyboardBrightnessClient") as? NSObject.Type
        let isUsable = [Self.copyIDs, Self.get, Self.set].allSatisfy { type?.instancesRespond(to: $0) == true }
        client = isUsable ? type?.init() : nil
    }

    func read() -> Double? {
        guard let client, let keyboard = keyboards().first else { return nil }
        let level = unsafeBitCast(client.method(for: Self.get), to: Get.self)(client, Self.get, keyboard)
        return level.isFinite ? Double(min(max(level, 0), 1)) : nil
    }

    func write(_ value: Double) {
        guard let client else { return }
        let set = unsafeBitCast(client.method(for: Self.set), to: Set.self)
        for keyboard in keyboards() { _ = set(client, Self.set, Float(value), keyboard) }
    }

    private func keyboards() -> [UInt64] {
        guard let client else { return [] }
        let copy = unsafeBitCast(client.method(for: Self.copyIDs), to: CopyIDs.self)
        let identifiers = copy(client, Self.copyIDs)?.takeRetainedValue() as? [NSNumber]
        return identifiers?.map(\.uint64Value) ?? []
    }
}

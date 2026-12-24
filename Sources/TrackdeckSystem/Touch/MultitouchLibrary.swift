import Foundation
import TrackdeckCore

typealias MTDevicePointer = UnsafeMutableRawPointer
typealias MTContactCallback = @convention(c) (
    MTDevicePointer?, UnsafeRawPointer?, Int, Double, Int, UnsafeMutableRawPointer?
) -> Void

struct MultitouchLibrary: @unchecked Sendable {
    typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
    typealias Register = @convention(c) (MTDevicePointer, MTContactCallback, UnsafeMutableRawPointer?) -> Bool
    typealias Unregister = @convention(c) (MTDevicePointer, MTContactCallback) -> Bool
    typealias Start = @convention(c) (MTDevicePointer, Int32) -> Int32
    typealias Stop = @convention(c) (MTDevicePointer) -> Int32
    typealias Query = @convention(c) (MTDevicePointer) -> Bool
    typealias GetIdentifier = @convention(c) (MTDevicePointer, UnsafeMutablePointer<UInt64>) -> Int32
    typealias GetFamily = @convention(c) (MTDevicePointer, UnsafeMutablePointer<Int32>) -> Int32
    typealias GetSize = @convention(c) (MTDevicePointer, UnsafeMutablePointer<Int32>, UnsafeMutablePointer<Int32>) -> Int32
    typealias CreateActuator = @convention(c) (UInt64) -> Unmanaged<CFTypeRef>?
    typealias OpenActuator = @convention(c) (CFTypeRef) -> Int32
    typealias Actuate = @convention(c) (CFTypeRef, Int32, UInt32, Float, Float) -> Int32

    let createList: CreateList
    let register: Register
    let unregister: Unregister
    let start: Start
    let stop: Stop
    let isRunning: Query
    let isBuiltIn: Query?
    let isAlive: Query?
    let identifier: GetIdentifier
    let family: GetFamily?
    let size: GetSize
    let createActuator: CreateActuator?
    let openActuator: OpenActuator?
    let actuate: Actuate?

    static let shared: MultitouchLibrary? = MultitouchLibrary()

    private init?() {
        guard let image = DynamicImage(privateFramework: "MultitouchSupport"),
              let createList = image.function("MTDeviceCreateList", as: CreateList.self),
              let register = image.function("MTRegisterContactFrameCallbackWithRefcon", as: Register.self),
              let unregister = image.function("MTUnregisterContactFrameCallback", as: Unregister.self),
              let start = image.function("MTDeviceStart", as: Start.self),
              let stop = image.function("MTDeviceStop", as: Stop.self),
              let isRunning = image.function("MTDeviceIsRunning", as: Query.self),
              let identifier = image.function("MTDeviceGetDeviceID", as: GetIdentifier.self),
              let size = image.function("MTDeviceGetSensorSurfaceDimensions", as: GetSize.self)
        else { return nil }
        self.createList = createList
        self.register = register
        self.unregister = unregister
        self.start = start
        self.stop = stop
        self.isRunning = isRunning
        self.identifier = identifier
        self.size = size
        isBuiltIn = image.function("MTDeviceIsBuiltIn", as: Query.self)
        isAlive = image.function("MTDeviceIsAlive", as: Query.self)
        family = image.function("MTDeviceGetFamilyID", as: GetFamily.self)
        createActuator = image.function("MTActuatorCreateFromDeviceID", as: CreateActuator.self)
        openActuator = image.function("MTActuatorOpen", as: OpenActuator.self)
        actuate = image.function("MTActuatorActuate", as: Actuate.self)
    }

    func trackpads() -> [Trackpad] {
        guard let list = createList()?.takeRetainedValue() else { return [] }
        return (0..<CFArrayGetCount(list)).compactMap { index in
            guard let raw = CFArrayGetValueAtIndex(list, index) else { return nil }
            let pointer = UnsafeMutableRawPointer(mutating: raw)
            var width: Int32 = 0
            var height: Int32 = 0
            var familyID: Int32 = 0
            var deviceID: UInt64 = 0
            _ = size(pointer, &width, &height)
            _ = family?(pointer, &familyID)
            let hasID = identifier(pointer, &deviceID) == 0
            guard let surface = TrackpadFilter.surface(
                family: Int(familyID), width: Int(width), height: Int(height), isBuiltIn: isBuiltIn?(pointer) ?? false
            ) else { return nil }
            _ = Unmanaged<AnyObject>.fromOpaque(raw).retain()
            return Trackpad(pointer: pointer, deviceID: hasID ? deviceID : nil, surface: surface)
        }
    }
}

struct Trackpad {
    let pointer: MTDevicePointer
    let deviceID: UInt64?
    let surface: PadSurface
}

enum TrackpadFilter {
    private static let mouseFamilies: Set<Int> = [112, 113]

    static func surface(family: Int, width: Int, height: Int, isBuiltIn: Bool) -> PadSurface? {
        guard !mouseFamilies.contains(family) else { return nil }
        guard width > 0, height > 0 else { return isBuiltIn ? .builtIn : nil }
        let surface = PadSurface(width: Double(width) / 100, height: Double(height) / 100)
        guard (70...400).contains(surface.width), (40...400).contains(surface.height),
              surface.width >= surface.height else { return nil }
        return surface
    }
}

struct DynamicImage {
    private let handle: UnsafeMutableRawPointer

    init?(path: String) {
        guard let handle = dlopen(path, RTLD_LAZY) else { return nil }
        self.handle = handle
    }

    init?(privateFramework name: String) {
        self.init(path: "/System/Library/PrivateFrameworks/\(name).framework/\(name)")
    }

    func function<Signature>(_ name: String, as type: Signature.Type) -> Signature? {
        dlsym(handle, name).map { unsafeBitCast($0, to: type) }
    }
}

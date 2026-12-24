import Carbon.HIToolbox
import CoreGraphics
import TrackdeckCore

enum SystemHotKey: Int32, CaseIterable {
    case screenshotFull = 28
    case screenshotArea = 30
    case missionControl = 32
    case appWindows = 33
    case showDesktop = 36
    case spotlight = 64
    case desktopLeft = 79
    case desktopRight = 81
    case screenshotPanel = 184

    var standard: KeyStroke {
        switch self {
        case .screenshotFull: KeyStroke(20, [.maskCommand, .maskShift])
        case .screenshotArea: KeyStroke(21, [.maskCommand, .maskShift])
        case .screenshotPanel: KeyStroke(23, [.maskCommand, .maskShift])
        case .missionControl: KeyStroke(126, .maskControl)
        case .appWindows: KeyStroke(125, .maskControl)
        case .showDesktop: KeyStroke(103)
        case .spotlight: KeyStroke(49, .maskCommand)
        case .desktopLeft: KeyStroke(123, .maskControl)
        case .desktopRight: KeyStroke(124, .maskControl)
        }
    }
}

struct KeyboardMap {
    var stroke: (Character, CGEventFlags) -> KeyStroke
    var hotKey: (SystemHotKey) -> KeyStroke

    static let american = KeyboardMap(
        stroke: { character, flags in KeyStroke(americanCodes[character] ?? 0, flags) },
        hotKey: { $0.standard }
    )

    init(
        stroke: @escaping (Character, CGEventFlags) -> KeyStroke, hotKey: @escaping (SystemHotKey) -> KeyStroke
    ) {
        self.stroke = stroke
        self.hotKey = hotKey
    }

    init(codes: [Character: LayoutReader.Found]) {
        self.init(
            stroke: { character, flags in
                guard let found = codes[character] else { return Self.american.stroke(character, flags) }
                return KeyStroke(found.keyCode, found.needsShift ? flags.union(.maskShift) : flags)
            },
            hotKey: { HotKeyReader.stroke(for: $0) ?? $0.standard }
        )
    }

    private static let americanCodes: [Character: UInt16] = [
        "a": 0, "c": 8, "f": 3, "m": 46, "q": 12, "r": 15, "t": 17, "v": 9, "w": 13, "x": 7, "z": 6,
        "[": 33, "]": 30, "=": 24, "+": 24, "-": 27,
    ]
}

@MainActor
final class KeyboardMapCache {
    private let center: NotificationCenter
    private let readCodes: () -> [Character: LayoutReader.Found]
    private var cached: KeyboardMap?
    private var observers: [NSObjectProtocol] = []

    init(
        center: NotificationCenter = DistributedNotificationCenter.default(),
        readCodes: @escaping () -> [Character: LayoutReader.Found] = LayoutReader.codes
    ) {
        self.center = center
        self.readCodes = readCodes
        let names = [kTISNotifySelectedKeyboardInputSourceChanged, kTISNotifyEnabledKeyboardInputSourcesChanged]
        observers = names.compactMap { $0 }.map { name in
            center.addObserver(forName: Notification.Name(name as String), object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.cached = nil }
            }
        }
    }

    deinit { observers.forEach(center.removeObserver) }

    var map: KeyboardMap {
        if let cached { return cached }
        let map = KeyboardMap(codes: readCodes())
        cached = map
        return map
    }
}

private enum HotKeyReader {
    private typealias Read = @convention(c) (
        Int32, UnsafeMutablePointer<UInt16>, UnsafeMutablePointer<UInt16>, UnsafeMutablePointer<UInt64>
    ) -> Int32

    private static let read = DynamicImage(
        path: "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
    )?.function("CGSGetSymbolicHotKeyValue", as: Read.self)

    static func stroke(for hotKey: SystemHotKey) -> KeyStroke? {
        var character: UInt16 = 0
        var keyCode: UInt16 = 0
        var flags: UInt64 = 0
        guard let read, read(hotKey.rawValue, &character, &keyCode, &flags) == 0, keyCode < 128 else { return nil }
        let allowed: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl, .maskShift, .maskSecondaryFn]
        return KeyStroke(keyCode, CGEventFlags(rawValue: flags).intersection(allowed))
    }
}

enum LayoutReader {
    struct Found: Equatable {
        var keyCode: UInt16
        var needsShift: Bool
    }

    static func codes() -> [Character: Found] {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return [:] }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else { return [:] }
        return withExtendedLifetime(data) {
            bytes.withMemoryRebound(to: UCKeyboardLayout.self, capacity: 1) { layout in
                var codes: [Character: Found] = [:]
                for needsShift in [false, true] {
                    for keyCode in UInt16(0)..<51 {
                        guard let character = translate(keyCode, needsShift: needsShift, layout),
                              codes[character] == nil else { continue }
                        codes[character] = Found(keyCode: keyCode, needsShift: needsShift)
                    }
                }
                return codes
            }
        }
    }

    private static func translate(
        _ keyCode: UInt16, needsShift: Bool, _ layout: UnsafePointer<UCKeyboardLayout>
    ) -> Character? {
        var deadKeys: UInt32 = 0
        var length = 0
        var units = [UniChar](repeating: 0, count: 4)
        let modifiers = UInt32((cmdKey | (needsShift ? shiftKey : 0)) >> 8) & 0xFF
        let status = UCKeyTranslate(
            layout, keyCode, UInt16(kUCKeyActionDown), modifiers, UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, units.count, &length, &units
        )
        guard status == noErr, length > 0 else { return nil }
        let text = String(utf16CodeUnits: units, count: length)
        return text.count == 1 ? text.first : nil
    }
}

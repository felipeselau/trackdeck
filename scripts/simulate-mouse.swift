import AppKit

typealias ConnectionID = @convention(c) () -> Int32
typealias ActiveSpace = @convention(c) (Int32) -> UInt64

let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
let connection = unsafeBitCast(dlsym(library, "CGSMainConnectionID"), to: ConnectionID.self)
let activeSpace = unsafeBitCast(dlsym(library, "CGSGetActiveSpace"), to: ActiveSpace.self)

func space() -> UInt64 { activeSpace(connection()) }

func overviewWindows() -> Int {
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    return windows.filter {
        $0[kCGWindowOwnerName as String] as? String == "Dock" && ($0[kCGWindowLayer as String] as? Int ?? 0) < 20
            && ($0[kCGWindowLayer as String] as? Int ?? 0) > 0
    }.count
}

func pointer() -> CGPoint { CGEvent(source: nil)?.location ?? .zero }

func wait(_ seconds: Double) { RunLoop.current.run(until: Date(timeIntervalSinceNow: seconds)) }

func post(_ type: CGEventType, _ button: Int = 2, dx: Double = 0, dy: Double = 0) {
    let from = pointer()
    let event = CGEvent(
        mouseEventSource: nil, mouseType: type, mouseCursorPosition: CGPoint(x: from.x + dx, y: from.y + dy),
        mouseButton: CGMouseButton(rawValue: UInt32(button))!
    )!
    if type != .mouseMoved { event.setIntegerValueField(.mouseEventButtonNumber, value: Int64(button)) }
    event.setDoubleValueField(.mouseEventDeltaX, value: dx)
    event.setDoubleValueField(.mouseEventDeltaY, value: dy)
    event.post(tap: .cghidEventTap)
}

func drag(_ button: Int, _ x: Double, _ y: Double) {
    post(.otherMouseDown, button)
    wait(0.05)
    for _ in 0 ..< 15 {
        post(.otherMouseDragged, button, dx: x * 5, dy: y * 5)
        wait(0.012)
    }
    post(.otherMouseUp, button)
    wait(1.2)
}

func hyper(_ isDown: Bool) {
    let keys: [(CGKeyCode, UInt64, CGEventFlags)] = [(59, 0x1, .maskControl), (58, 0x20, .maskAlternate), (55, 0x8, .maskCommand)]
    var held = CGEventFlags()
    for (index, key) in keys.enumerated() {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: key.0, keyDown: isDown)!
        let down = isDown ? Array(keys[...index]) : Array(keys[(index + 1)...])
        held = down.reduce(CGEventFlags()) { $0.union($1.2).union(CGEventFlags(rawValue: $1.1)) }
        event.type = .flagsChanged
        event.flags = held
        event.post(tap: .cghidEventTap)
        wait(0.03)
    }
}

final class Probe: NSView {
    var received: [String] = []
    override func otherMouseDown(with event: NSEvent) { received.append("down \(event.buttonNumber)") }
    override func otherMouseUp(with event: NSEvent) { received.append("up \(event.buttonNumber)") }
    override func otherMouseDragged(with event: NSEvent) { received.append("drag \(event.buttonNumber)") }
}

var failures = 0
func report(_ name: String, _ passed: Bool, _ detail: String = "") {
    if !passed { failures += 1 }
    print(passed ? "ok  " : "FAIL", name, detail)
}

guard CGPreflightPostEventAccess() else {
    print("This process may not post events")
    exit(2)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let front = NSWorkspace.shared.frontmostApplication
let start = pointer()
let screen = NSScreen.screens[0].frame
let panel = NSPanel(
    contentRect: NSRect(x: screen.midX - 100, y: screen.midY - 100, width: 200, height: 200),
    styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
)
let probe = Probe(frame: NSRect(x: 0, y: 0, width: 200, height: 200))
panel.contentView = probe
panel.level = .statusBar
panel.collectionBehavior = [.canJoinAllSpaces, .stationary]
panel.orderFrontRegardless()
let center = CGPoint(x: screen.midX, y: screen.midY)
CGWarpMouseCursorPosition(center)
wait(0.4)

let button = 2
let calm = overviewWindows()
let firstSpace = space()

post(.otherMouseDown, button)
wait(0.08)
post(.otherMouseUp, button)
wait(0.4)
report("a click stays an ordinary click", probe.received == ["down \(button)", "up \(button)"], "\(probe.received)")
probe.received = []

for (name, y) in [("up opens Mission Control", -1.0), ("down shows the app windows", 1.0)] {
    drag(button, 0, y)
    let open = overviewWindows()
    report(name, open > calm, "\(calm) -> \(open)")
    report("the pointer stayed still", hypot(pointer().x - center.x, pointer().y - center.y) < 2, "\(pointer())")
    if open > calm { drag(button, 0, y) }
    report("the same drag closes it", overviewWindows() == calm, "\(overviewWindows())")
}
drag(button, 1, 1)
report("a diagonal does nothing", overviewWindows() == calm && space() == firstSpace)

drag(button, 1, 0)
let right = space()
drag(button, -1, 0)
let back = space()
print("info desktops: \(firstSpace), right \(right), left \(back)")
if right == firstSpace, back != firstSpace { drag(button, 1, 0) }
report("the desktop is the first one again", space() == firstSpace)
report("no drag reached the window below", probe.received.isEmpty, "\(probe.received)")

hyper(true)
wait(0.4)
for _ in 0 ..< 15 {
    post(.mouseMoved, dy: -5)
    wait(0.012)
}
wait(1)
hyper(false)
wait(0.6)
let opened = overviewWindows()
report("the held key and the mouse open Mission Control", opened > calm, "\(calm) -> \(opened)")
if opened > calm { drag(button, 0, -1) }
post(.mouseMoved, dx: 30)
wait(0.2)
report("the pointer is free again", abs(pointer().x - center.x) > 10, "\(pointer())")

panel.orderOut(nil)
CGWarpMouseCursorPosition(start)
front?.activate()
wait(0.3)
let flags = CGEventSource.flagsState(.combinedSessionState).intersection([.maskCommand, .maskControl, .maskAlternate, .maskShift])
report("no key is left held", flags.isEmpty)
print(failures == 0 ? "all passed" : "\(failures) failed")
exit(failures == 0 ? 0 : 1)

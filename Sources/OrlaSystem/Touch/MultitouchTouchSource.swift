import AppKit
import OrlaCore

public enum TouchSourceError: Error {
    case unavailable
    case noTrackpad
}

@MainActor
public final class MultitouchTouchSource: TouchSource {
    public var onFrame: ((TouchFrame, PadSurface) -> Void)?
    public var onInterrupted: (() -> Void)?

    private struct Attached {
        let trackpad: Trackpad
        let slot: Int
    }

    private let mailbox = FrameMailbox()
    private var attached: [Attached] = []
    private var arbiter = DeviceArbiter()
    private var isStarted = false
    private var needsRescan = true
    private var isAsleep = false
    private var rescan: Task<Void, Never>?
    private var hotplug: TrackpadHotplug?
    private var observers: [NSObjectProtocol] = []

    public init() {
        hotplug = TrackpadHotplug { [weak self] in self?.devicesChanged() }
        let center = NSWorkspace.shared.notificationCenter
        observers = [
            center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.willSleep() }
            },
            center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.didWake() }
            },
        ]
    }

    deinit {
        observers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
        rescan?.cancel()
        mailbox.close()
        for device in attached { Self.halt(device.trackpad, slot: device.slot) }
    }

    public func start() throws {
        guard !isStarted else { return }
        guard let library = MultitouchLibrary.shared else { throw TouchSourceError.unavailable }
        mailbox.open()
        if needsRescan || attached.isEmpty { replaceDevices(library) }
        guard !attached.isEmpty else {
            mailbox.close()
            throw TouchSourceError.noTrackpad
        }
        isStarted = true
        runDevices(library)
    }

    public func stop() {
        guard isStarted else { return }
        isStarted = false
        rescan?.cancel()
        mailbox.close()
        arbiter = DeviceArbiter()
        haltDevices()
    }

    private func replaceDevices(_ library: MultitouchLibrary) {
        haltDevices()
        attached = library.trackpads().map { Attached(trackpad: $0, slot: ContactRelay.shared.makeSlot()) }
        needsRescan = false
    }

    private func runDevices(_ library: MultitouchLibrary) {
        for device in attached {
            ContactRelay.shared.connect(slot: device.slot) { [weak self, mailbox] frame in
                guard mailbox.post(frame) else { return }
                DispatchQueue.main.async { MainActor.assumeIsolated { self?.deliver() } }
            }
            let token = UnsafeMutableRawPointer(bitPattern: device.slot)
            _ = library.register(device.trackpad.pointer, contactRelayCallback, token)
            if !library.isRunning(device.trackpad.pointer) { _ = library.start(device.trackpad.pointer, 0) }
        }
    }

    private func haltDevices() {
        for device in attached { Self.halt(device.trackpad, slot: device.slot) }
    }

    private nonisolated static func halt(_ trackpad: Trackpad, slot: Int) {
        guard let library = MultitouchLibrary.shared, ContactRelay.shared.disconnect(slot: slot) else { return }
        _ = library.unregister(trackpad.pointer, contactRelayCallback)
        guard library.isAlive?(trackpad.pointer) ?? true, library.isRunning(trackpad.pointer) else { return }
        _ = library.stop(trackpad.pointer)
    }

    private func deliver() {
        for frame in mailbox.drain() {
            guard let device = attached.first(where: { $0.slot == frame.device }) else { continue }
            arbiter.accept(frame).forEach { emit($0, from: device.trackpad) }
        }
    }

    private func emit(_ frame: TouchFrame, from trackpad: Trackpad?) {
        if !frame.touches.isEmpty {
            PadActivity.shared.recordTouch(at: ProcessInfo.processInfo.systemUptime, deviceID: trackpad?.deviceID)
        }
        onFrame?(frame, trackpad?.surface ?? .builtIn)
    }

    private func liftEverything() {
        let surface = attached.first { $0.slot == arbiter.owner }?.trackpad
        guard let frame = arbiter.liftAll(at: ProcessInfo.processInfo.systemUptime) else { return }
        emit(frame, from: surface)
    }

    private func devicesChanged() {
        needsRescan = true
        guard isStarted, !isAsleep else { return }
        scheduleRescan(after: .milliseconds(400))
    }

    private func willSleep() {
        isAsleep = true
        needsRescan = true
        guard isStarted else { return }
        rescan?.cancel()
        _ = mailbox.drain()
        haltDevices()
        liftEverything()
    }

    private func didWake() {
        isAsleep = false
        needsRescan = true
        guard isStarted else { return }
        scheduleRescan(after: .seconds(1))
    }

    private func scheduleRescan(after delay: Duration) {
        rescan?.cancel()
        rescan = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.performRescan()
        }
    }

    private func performRescan() {
        guard isStarted, let library = MultitouchLibrary.shared else { return }
        _ = mailbox.drain()
        haltDevices()
        liftEverything()
        guard isStarted else { return }
        replaceDevices(library)
        runDevices(library)
    }
}

private let contactRelayCallback: MTContactCallback = { _, contacts, count, _, _, token in
    ContactRelay.shared.receive(slot: Int(bitPattern: token), contacts: contacts, count: Int(Int32(truncatingIfNeeded: count)))
}

final class ContactRelay: @unchecked Sendable {
    static let shared = ContactRelay()

    private let lock = NSLock()
    private var nextSlot = 1
    private var sinks: [Int: (DeviceFrame) -> Void] = [:]

    func makeSlot() -> Int {
        lock.withLock {
            defer { nextSlot += 1 }
            return nextSlot
        }
    }

    func connect(slot: Int, sink: @escaping (DeviceFrame) -> Void) {
        lock.withLock { sinks[slot] = sink }
    }

    func disconnect(slot: Int) -> Bool {
        lock.withLock { sinks.removeValue(forKey: slot) != nil }
    }

    func receive(slot: Int, contacts: UnsafeRawPointer?, count: Int) {
        guard let sink = lock.withLock({ sinks[slot] }),
              let decoded = ContactDecoder.decode(contacts, count: count) else { return }
        sink(DeviceFrame(device: slot, time: ProcessInfo.processInfo.systemUptime, contacts: decoded))
    }
}

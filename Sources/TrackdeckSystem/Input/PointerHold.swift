import CoreGraphics
import Foundation

struct PointerDevice: Sendable {
    var associate: @Sendable (Bool) -> Void
    var warp: @Sendable (CGPoint) -> Void
    var location: @Sendable () -> CGPoint?
    var now: @Sendable () -> TimeInterval
    var lastTouch: @Sendable () -> TimeInterval

    static let system = PointerDevice(
        associate: { CGAssociateMouseAndMouseCursorPosition($0 ? 1 : 0) },
        warp: { CGWarpMouseCursorPosition($0) },
        location: { CGEvent(source: nil)?.location },
        now: { ProcessInfo.processInfo.systemUptime },
        lastTouch: { PadActivity.shared.lastTouch }
    )
}

final class PointerHold: @unchecked Sendable {
    static let timeout: TimeInterval = 1
    static let drift: CGFloat = 1

    var onExpire: (@Sendable () -> Void)?

    private let device: PointerDevice
    private let lock = NSLock()
    private let queue = DispatchQueue(label: "trackdeck.pointer-watchdog", qos: .userInteractive)
    private var timer: DispatchSourceTimer?
    private var anchor: CGPoint?
    private var renewed: TimeInterval = 0
    private var engaged = false

    init(device: PointerDevice = .system) {
        self.device = device
    }

    deinit { release() }

    var isHeld: Bool { lock.withLock { engaged } }

    func hold() {
        lock.withLock {
            renewed = device.now()
            guard !engaged else { return }
            engaged = true
            anchor = device.location()
            startWatchdog()
            device.associate(false)
        }
    }

    func release() {
        lock.withLock { releaseLocked() }
    }

    func correct(_ location: CGPoint) {
        lock.withLock {
            guard engaged, let anchor else { return }
            if abs(location.x - anchor.x) > Self.drift || abs(location.y - anchor.y) > Self.drift {
                device.warp(anchor)
            }
        }
    }

    func releaseIfAbandoned() {
        let didExpire = lock.withLock {
            guard engaged, device.now() - max(renewed, device.lastTouch()) > Self.timeout else { return false }
            releaseLocked()
            return true
        }
        if didExpire { onExpire?() }
    }

    private func releaseLocked() {
        guard engaged else { return }
        engaged = false
        anchor = nil
        timer?.cancel()
        timer = nil
        device.associate(true)
    }

    private func startWatchdog() {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 0.25, repeating: 0.25, leeway: .milliseconds(50))
        timer.setEventHandler { [weak self] in self?.releaseIfAbandoned() }
        self.timer = timer
        timer.resume()
    }
}

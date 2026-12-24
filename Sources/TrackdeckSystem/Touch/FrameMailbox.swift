import Foundation
import TrackdeckCore

struct DeviceFrame: Equatable, Sendable {
    var device: Int
    var time: TimeInterval
    var contacts: [Contact]
}

final class FrameMailbox: @unchecked Sendable {
    static let backlogLimit = 8

    private let lock = NSLock()
    private var pending: [DeviceFrame] = []
    private var isOpen = false
    private var isDrainScheduled = false

    func open() {
        lock.withLock { isOpen = true }
    }

    func close() {
        lock.withLock {
            isOpen = false
            pending.removeAll()
        }
    }

    func post(_ frame: DeviceFrame) -> Bool {
        lock.withLock {
            guard isOpen else { return false }
            if pending.count >= Self.backlogLimit, let last = pending.last, last.device == frame.device,
               last.contacts.map(\.identifier) == frame.contacts.map(\.identifier) {
                var merged = frame
                for index in merged.contacts.indices where last.contacts[index].isLanding {
                    merged.contacts[index].isLanding = true
                }
                pending[pending.count - 1] = merged
            } else {
                pending.append(frame)
            }
            guard !isDrainScheduled else { return false }
            isDrainScheduled = true
            return true
        }
    }

    func drain() -> [DeviceFrame] {
        lock.withLock {
            isDrainScheduled = false
            defer { pending.removeAll(keepingCapacity: true) }
            return pending
        }
    }
}

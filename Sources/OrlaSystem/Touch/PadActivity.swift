import Foundation

final class PadActivity: @unchecked Sendable {
    static let shared = PadActivity()

    private let lock = NSLock()
    private var touchTime = -TimeInterval.infinity
    private var hardwareID: UInt64?

    var lastTouch: TimeInterval { lock.withLock { touchTime } }
    var lastDeviceID: UInt64? { lock.withLock { hardwareID } }

    func recordTouch(at time: TimeInterval, deviceID: UInt64?) {
        lock.withLock {
            touchTime = time
            hardwareID = deviceID ?? hardwareID
        }
    }
}

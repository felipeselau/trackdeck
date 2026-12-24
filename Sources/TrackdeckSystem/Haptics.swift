import AppKit

@MainActor
public final class Haptics {
    private static let lightTap: Int32 = 3
    private static let minimumInterval: TimeInterval = 0.015

    private let actuator = TrackpadActuator()
    private var lastTick: TimeInterval = 0

    public init() {}

    public func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        guard now - lastTick >= Self.minimumInterval else { return }
        lastTick = now
        actuator.actuate(Self.lightTap, on: PadActivity.shared.lastDeviceID) {
            DispatchQueue.main.async {
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
            }
        }
    }
}

final class TrackpadActuator: @unchecked Sendable {
    private let queue = DispatchQueue(label: "trackdeck.haptics", qos: .userInteractive)
    private var actuators: [UInt64: CFTypeRef] = [:]

    func actuate(_ pattern: Int32, on deviceID: UInt64?, orElse fallback: @escaping @Sendable () -> Void) {
        queue.async { [self] in
            if !perform(pattern, on: deviceID) { fallback() }
        }
    }

    private func perform(_ pattern: Int32, on deviceID: UInt64?) -> Bool {
        guard let deviceID, let actuate = MultitouchLibrary.shared?.actuate else { return false }
        if let actuator = actuators[deviceID], actuate(actuator, pattern, 0, 0, 0) == 0 { return true }
        actuators[deviceID] = open(deviceID)
        guard let actuator = actuators[deviceID] else { return false }
        return actuate(actuator, pattern, 0, 0, 0) == 0
    }

    private func open(_ deviceID: UInt64) -> CFTypeRef? {
        guard let library = MultitouchLibrary.shared,
              let actuator = library.createActuator?(deviceID)?.takeRetainedValue(),
              library.openActuator?(actuator) == 0 else { return nil }
        return actuator
    }
}

import Foundation
import OrlaCore

struct DeviceArbiter {
    private(set) var owner: Int?
    private var hasPrimed = false
    private var seen: Set<Int> = []
    private var waitingForLift: Set<Int> = []

    mutating func accept(_ frame: DeviceFrame) -> [TouchFrame] {
        let isTouching = !frame.contacts.isEmpty
        let isFirstSighting = seen.insert(frame.device).inserted
        let lifted = TouchFrame(time: frame.time, touches: [])

        if let owner, owner != frame.device {
            if isTouching { waitingForLift.insert(frame.device) } else { waitingForLift.remove(frame.device) }
            return []
        }
        if waitingForLift.contains(frame.device) {
            if !isTouching { waitingForLift.remove(frame.device) }
            return []
        }
        guard isTouching else {
            defer {
                owner = nil
                hasPrimed = true
            }
            return owner != nil || !hasPrimed ? [lifted] : []
        }

        let touching = TouchFrame(time: frame.time, touches: frame.contacts.map {
            Touch(id: TouchID.make(device: frame.device, contact: $0.identifier), position: $0.position)
        })
        guard owner == nil else { return [touching] }

        let isLanding = frame.contacts.allSatisfy(\.isLanding)
        if isFirstSighting, hasPrimed, !isLanding {
            waitingForLift.insert(frame.device)
            return []
        }
        owner = frame.device
        guard isLanding else { return [touching] }
        hasPrimed = true
        return [lifted, touching]
    }

    mutating func liftAll(at time: TimeInterval) -> TouchFrame? {
        let wasOwned = owner != nil
        owner = nil
        hasPrimed = hasPrimed || wasOwned
        seen.removeAll()
        waitingForLift.removeAll()
        return wasOwned ? TouchFrame(time: time, touches: []) : nil
    }
}

import Foundation

struct ClickPairing {
    enum Phase { case down, up }

    private var swallowed: Set<Int64> = []

    mutating func shouldSwallow(_ phase: Phase, button: Int64, isWanted: () -> Bool) -> Bool {
        switch phase {
        case .down:
            guard isWanted() else {
                swallowed.remove(button)
                return false
            }
            swallowed.insert(button)
            return true
        case .up:
            return swallowed.remove(button) != nil
        }
    }
}

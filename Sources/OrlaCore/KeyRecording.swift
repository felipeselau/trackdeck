public struct KeyRecording: Sendable {
    public private(set) var keys: Set<ActivationKey> = []

    public init() {}

    public mutating func heldChanged(_ held: Set<ActivationKey>) -> Set<ActivationKey>? {
        guard held.isEmpty else {
            keys.formUnion(held)
            return nil
        }
        defer { keys = [] }
        return keys.isEmpty ? nil : keys
    }
}

public extension ActivationKey {
    private static let codes: [UInt16: ActivationKey] = [
        105: .f13, 107: .f14, 113: .f15, 106: .f16, 64: .f17, 79: .f18, 80: .f19, 90: .f20,
    ]

    static let functionRow = Set(codes.values)

    static func functionRowKey(_ keyCode: UInt16) -> ActivationKey? { codes[keyCode] }

    var functionRowCode: UInt16? { Self.codes.first { $0.value == self }?.key }
}

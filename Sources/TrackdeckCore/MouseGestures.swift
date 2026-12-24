public enum PointerSource: Sendable { case trackpad, mouse }

public enum DragDirection: String, Codable, Hashable, Sendable, CaseIterable {
    case up, down, left, right
}

public enum MouseSpot: Hashable, Sendable, CaseIterable {
    case click
    case drag(DragDirection)

    public static var allCases: [MouseSpot] { DragDirection.allCases.map(MouseSpot.drag) + [.click] }
}

public struct MouseGestures: Codable, Hashable, Sendable {
    public static let thumbButton = 5
    public static let buttons = 2 ... 31

    public var isEnabled = true
    public var button: Int? = MouseGestures.thumbButton
    public var usesActivationKey = true
    public var up = PadAction.system(.missionControl)
    public var down = PadAction.system(.appWindows)
    public var left = PadAction.system(.desktopLeft)
    public var right = PadAction.system(.desktopRight)
    public var click: PadAction? = .system(.missionControl)

    public init() {}

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? isEnabled
        button = try values.decodeIfPresent(Int.self, forKey: .button).flatMap { Self.buttons.contains($0) ? $0 : nil }
        usesActivationKey = try values.decodeIfPresent(Bool.self, forKey: .usesActivationKey) ?? usesActivationKey
        up = try values.decodeIfPresent(PadAction.self, forKey: .up) ?? up
        down = try values.decodeIfPresent(PadAction.self, forKey: .down) ?? down
        left = try values.decodeIfPresent(PadAction.self, forKey: .left) ?? left
        right = try values.decodeIfPresent(PadAction.self, forKey: .right) ?? right
        click = try values.decodeIfPresent(PadAction.self, forKey: .click)
    }

    public static let masterPreset = MouseGestures()

    public subscript(direction: DragDirection) -> PadAction {
        get {
            switch direction {
            case .up: up
            case .down: down
            case .left: left
            case .right: right
            }
        }
        set {
            switch direction {
            case .up: up = newValue
            case .down: down = newValue
            case .left: left = newValue
            case .right: right = newValue
            }
        }
    }

    public mutating func choose(button next: Int?) {
        guard next != button else { return }
        button = next
        if next != Self.thumbButton { click = nil }
    }
}

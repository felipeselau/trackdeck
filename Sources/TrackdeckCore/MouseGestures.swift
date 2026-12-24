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
    public static let usableButtons = 2 ... 31

    public var isEnabled = true
    public var buttons: Set<Int> = [2, 3, 4, 5]
    public var usesActivationKey = true
    public var up = PadAction.system(.missionControl)
    public var down = PadAction.system(.appWindows)
    public var left = PadAction.system(.desktopLeft)
    public var right = PadAction.system(.desktopRight)
    public var click: PadAction?
    public var excludedApps: Set<String> = []
    public var sensitivity = 1.0

    public init() {}

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? isEnabled
        buttons = (try values.decodeIfPresent(Set<Int>.self, forKey: .buttons) ?? buttons).filter(Self.usableButtons.contains)
        usesActivationKey = try values.decodeIfPresent(Bool.self, forKey: .usesActivationKey) ?? usesActivationKey
        up = try values.decodeIfPresent(PadAction.self, forKey: .up) ?? up
        down = try values.decodeIfPresent(PadAction.self, forKey: .down) ?? down
        left = try values.decodeIfPresent(PadAction.self, forKey: .left) ?? left
        right = try values.decodeIfPresent(PadAction.self, forKey: .right) ?? right
        click = try values.decodeIfPresent(PadAction.self, forKey: .click)
        excludedApps = try values.decodeIfPresent(Set<String>.self, forKey: .excludedApps) ?? excludedApps
        sensitivity = try values.decodeIfPresent(Double.self, forKey: .sensitivity) ?? sensitivity
    }

    public static let anyMouse = MouseGestures()

    public static let masterPreset: MouseGestures = {
        var preset = MouseGestures()
        preset.buttons = [5]
        preset.click = .system(.missionControl)
        return preset
    }()

    public func adopting(_ preset: MouseGestures) -> MouseGestures {
        var next = preset
        next.isEnabled = isEnabled
        next.usesActivationKey = usesActivationKey
        next.excludedApps = excludedApps
        next.sensitivity = sensitivity
        return next
    }

    public func works(inApp bundleID: String?) -> Bool {
        isEnabled && !(bundleID.map(excludedApps.contains) ?? false)
    }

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
}

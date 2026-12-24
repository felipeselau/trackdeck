import Foundation

public enum ActivationKey: String, Codable, Hashable, Sendable, CaseIterable {
    case leftCommand, rightCommand, anyCommand
    case leftOption, rightOption, anyOption
    case leftControl, rightControl, anyControl
    case leftShift, rightShift, anyShift
    case function
    case f13, f14, f15, f16, f17, f18, f19, f20
}

public enum IndicatorStyle: String, Codable, Hashable, Sendable, CaseIterable {
    case minimal, fullPad, hidden
}

public enum IndicatorPlacement: String, Codable, Hashable, Sendable, CaseIterable {
    case bottomOfScreen, besidePointer
}

public struct Preferences: Codable, Hashable, Sendable {
    public var isEnabled = true
    public var activationKeys: Set<ActivationKey> = [.rightCommand]
    public var indicatorStyle: IndicatorStyle = .fullPad
    public var indicatorPlacement: IndicatorPlacement = .bottomOfScreen
    public var isHapticsEnabled = true
    public var sensitivity = 1.0
    public var hasCompletedOnboarding = false
    public init() {}

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try values.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? isEnabled
        activationKeys = try values.decodeIfPresent(Set<ActivationKey>.self, forKey: .activationKeys) ?? activationKeys
        indicatorStyle = try values.decodeIfPresent(IndicatorStyle.self, forKey: .indicatorStyle) ?? indicatorStyle
        indicatorPlacement = try values.decodeIfPresent(IndicatorPlacement.self, forKey: .indicatorPlacement)
            ?? indicatorPlacement
        isHapticsEnabled = try values.decodeIfPresent(Bool.self, forKey: .isHapticsEnabled) ?? isHapticsEnabled
        sensitivity = try values.decodeIfPresent(Double.self, forKey: .sensitivity) ?? sensitivity
        hasCompletedOnboarding = try values.decodeIfPresent(Bool.self, forKey: .hasCompletedOnboarding)
            ?? hasCompletedOnboarding
    }
}

public struct Configuration: Codable, Hashable, Sendable {
    public static let currentVersion = 1
    public var version = Configuration.currentVersion
    public var preferences = Preferences()
    public var base: PadLayout
    public var appLayouts: [PadLayout]
    public var mouse = MouseGestures()

    public init(base: PadLayout, appLayouts: [PadLayout] = []) {
        self.base = base; self.appLayouts = appLayouts
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        version = try values.decodeIfPresent(Int.self, forKey: .version) ?? 1
        preferences = try values.decodeIfPresent(Preferences.self, forKey: .preferences) ?? Preferences()
        base = try values.decode(PadLayout.self, forKey: .base)
        appLayouts = try values.decodeIfPresent([PadLayout].self, forKey: .appLayouts) ?? []
        mouse = try values.decodeIfPresent(MouseGestures.self, forKey: .mouse) ?? mouse
    }

    public func layout(forBundleID bundleID: String?) -> PadLayout {
        guard let bundleID else { return base }
        return appLayouts.first { $0.bundleID == bundleID } ?? base
    }
}

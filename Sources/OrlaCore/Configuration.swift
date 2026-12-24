import Foundation

public enum ActivationKey: String, Codable, Hashable, Sendable, CaseIterable {
    case leftCommand, rightCommand, anyCommand
    case leftOption, rightOption, anyOption
    case leftControl, rightControl, anyControl
    case leftShift, rightShift, anyShift
    case function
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
}

public struct Configuration: Codable, Hashable, Sendable {
    public static let currentVersion = 1
    public var version = Configuration.currentVersion
    public var preferences = Preferences()
    public var base: PadLayout
    public var appLayouts: [PadLayout]

    public init(base: PadLayout, appLayouts: [PadLayout] = []) {
        self.base = base; self.appLayouts = appLayouts
    }

    public func layout(forBundleID bundleID: String?) -> PadLayout {
        guard let bundleID else { return base }
        return appLayouts.first { $0.bundleID == bundleID } ?? base
    }
}

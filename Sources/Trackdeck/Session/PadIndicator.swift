import TrackdeckCore

@MainActor
protocol PadIndicator: AnyObject {
    func show(_ live: PadLive, preferences: Preferences)
    func hide(afterOutcome: Bool)
}

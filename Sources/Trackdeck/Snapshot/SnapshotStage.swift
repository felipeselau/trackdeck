import TrackdeckCore
import TrackdeckSystem

@MainActor
final class SnapshotStage {
    let session: PadSession
    let model: SettingsModel
    let navigation: SettingsNavigation
    let flow = OnboardingFlow()

    init() {
        var configuration = Configuration.starter
        let safari = PadTemplate.all.first { $0.bundleIDs.contains("com.apple.Safari") } ?? PadTemplate.all.first { $0.kind == .app }
        if var layout = safari?.instantiate(bundleID: "com.apple.Safari") {
            layout.name = "Safari"
            configuration.appLayouts.append(layout)
        }
        if var layout = PadTemplate.all.first(where: { $0.kind == .general })?.instantiate(bundleID: "com.apple.Music") {
            layout.name = "Music"
            configuration.appLayouts.append(layout)
        }
        configuration.base.shapes = Exemplar.shapes
        let model = SettingsModel(store: nil, fallback: configuration)
        self.model = model
        session = PadSession(
            model: model, performer: PracticePerformer(), touch: ScriptedTouchSource(frames: [], loops: false),
            monitor: nil, frontmost: nil, indicator: nil
        ) {}
        session.status = .ready
        navigation = SettingsNavigation(place: .layout(configuration.base.id))
    }

    var base: PadLayout { model.configuration.base }

    func play(_ points: [PadPoint], lifts: Bool = false) {
        session.begin()
        session.receive(TouchFrame(time: 0.9, touches: []), surface: .builtIn)
        var time = 1.0
        for point in points {
            session.receive(TouchFrame(time: time, touches: [Touch(id: 1, position: point)]), surface: .builtIn)
            time += 1.0 / 60
        }
        if lifts { session.receive(TouchFrame(time: time, touches: []), surface: .builtIn) }
    }

    func slide(_ edge: PadEdge) {
        switch edge {
        case .left: play(DemoScript.line(from: PadPoint(x: 0.05, y: 0.4), to: PadPoint(x: 0.05, y: 0.62), count: 40))
        case .right: play(DemoScript.line(from: PadPoint(x: 0.95, y: 0.4), to: PadPoint(x: 0.95, y: 0.62), count: 40))
        case .bottom: play(DemoScript.line(from: PadPoint(x: 0.35, y: 0.06), to: PadPoint(x: 0.7, y: 0.06), count: 40))
        }
    }

    func rest(on index: Int, lifts: Bool = false) {
        let frames = ZoneMap(layout: base).buttonFrames()
        guard frames.indices.contains(index) else { return }
        let point = PadPoint(x: frames[index].midX, y: frames[index].midY)
        play(Array(repeating: point, count: 20), lifts: lifts)
    }
}

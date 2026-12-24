import AppKit

@main
@MainActor
enum TrackdeckMain {
    private static var delegate: NSApplicationDelegate?

    static func main() {
        let mode = LaunchMode.parse(CommandLine.arguments)
        let app = switch mode {
        case .snapshot, .film: SnapshotApplication.shared
        default: NSApplication.shared
        }
        switch mode {
        case .normal: run(app, AppDelegate(isDemo: false))
        case .demo: run(app, AppDelegate(isDemo: true))
        case .icon(let directory): AppIcon.export(to: directory)
        case .identity(let directory): AppIcon.exportIdentity(to: directory)
        case .snapshot(let directory): run(app, SnapshotDelegate(directory: directory))
        case .film(let directory): run(app, FilmDelegate(directory: directory))
        }
    }

    private static func run(_ app: NSApplication, _ delegate: NSApplicationDelegate) {
        app.setActivationPolicy(.accessory)
        self.delegate = delegate
        app.delegate = delegate
        app.run()
    }
}

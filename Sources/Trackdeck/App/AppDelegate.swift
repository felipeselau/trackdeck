import AppKit
import TrackdeckCore
import TrackdeckSystem

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let isDemo: Bool
    private var session: PadSession?
    private var windows: WindowCoordinator?
    private var statusItem: StatusItemController?
    private let indicator = IndicatorController()
    private var demo: DemoScript?

    init(isDemo: Bool) { self.isDemo = isDemo }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let session = isDemo ? makeDemo() : makeReal()
        let windows = WindowCoordinator(session: session, model: session.model)
        self.session = session
        self.windows = windows
        NSApp.mainMenu = MainMenu.make(target: self)
        statusItem = StatusItemController(session: session, model: session.model) { [weak windows] in
            windows?.showSettings()
        }
        indicator.warmUp(session.live, preferences: session.model.preferences)
        session.start()
        if isDemo {
            demo = DemoScript(session: session)
            demo?.play()
        } else if !session.model.preferences.hasCompletedOnboarding {
            windows.showOnboarding()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if session?.model.preferences.hasCompletedOnboarding == false {
            windows?.showOnboarding()
        } else {
            windows?.showSettings()
        }
        return true
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        demo?.stop()
        session?.shutDown()
        guard let problem = session?.model.saveProblem else { return .terminateNow }
        return confirmQuit(problem) ? .terminateNow : .terminateCancel
    }

    @objc func openSettings(_ sender: Any?) { windows?.showSettings() }

    private func confirmQuit(_ problem: String) -> Bool {
        let alert = NSAlert()
        alert.messageText = L("Your last changes are not saved")
        alert.informativeText = problem
        alert.addButton(withTitle: L("Cancel"))
        alert.addButton(withTitle: L("Quit Anyway"))
        NSApp.activate(ignoringOtherApps: true)
        let quits = alert.runModal() == .alertSecondButtonReturn
        if !quits { session?.start() }
        return quits
    }

    private func makeReal() -> PadSession {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        SettingsMigration.adoptFormerSettings(in: support, as: AppIdentity.settingsFolder)
        let directory = support.appendingPathComponent(AppIdentity.settingsFolder, isDirectory: true)
        let haptics = Haptics()
        return PadSession(
            model: SettingsModel(store: ConfigurationStore(directory: directory)),
            performer: ActionRunner(), touch: MultitouchTouchSource(), monitor: InputMonitor(),
            frontmost: FrontmostApp(), indicator: indicator
        ) { haptics.tick() }
    }

    private func makeDemo() -> PadSession {
        var configuration = Configuration.starter
        configuration.preferences.hasCompletedOnboarding = true
        return PadSession(
            model: SettingsModel(store: nil, fallback: configuration), performer: PracticePerformer(),
            touch: ScriptedTouchSource(frames: DemoScript.frames(for: configuration.base), loops: true),
            monitor: nil, frontmost: nil, indicator: indicator
        ) {}
    }
}

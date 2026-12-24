import AppKit
import OrlaCore

@MainActor
public final class ActionRunner {
    private let poster = EventPoster()
    private let apps = AppSwitcher()
    private let commands = SystemCommands()
    private let volume = AudioVolume()
    private let brightness = DisplayBrightness()
    private let backlight = KeyboardBacklight()
    private var steppers: [Level: LevelStepper] = [:]

    public init() {}

    public func run(_ action: PadAction) {
        if let effect = ActionPlanner(keyboard: .current()).plan(action) { perform(effect) }
    }

    public func step(_ function: SliderFunction, by steps: Int) {
        ActionPlanner(keyboard: .current()).plan(function, steps: steps).forEach(perform)
    }

    public func level(of function: SliderFunction) -> Double? {
        switch function {
        case .volume: volume.read()
        case .brightness: brightness.read()
        case .keyboardBrightness: backlight.read()
        default: nil
        }
    }

    private func perform(_ effect: Effect) {
        switch effect {
        case .events(let events):
            poster.post(events)
        case .changeLevel(let level, let steps, let size):
            change(level, steps: steps, size: size)
        case .toggleMute:
            volume.toggleMute()
        case .sleepDisplay:
            commands.sleepDisplay()
        case .lockScreen(let fallback):
            if !commands.lockScreen() { poster.post(fallback) }
        case .dock(let command, let fallback):
            if !commands.send(command) { poster.post(fallback) }
        case .switchApp(let steps):
            apps.step(by: steps)
        case .returnToLastApp:
            apps.returnToLast()
        case .openFile(let url):
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            NSWorkspace.shared.open(url)
        case .openLink(let url):
            NSWorkspace.shared.open(url)
        case .runShortcut(let arguments):
            commands.runShortcut(arguments)
        }
    }

    private func change(_ level: Level, steps: Int, size: Double) {
        let control: any LevelControl = switch level {
        case .volume: volume
        case .brightness: brightness
        case .keyboardBrightness: backlight
        }
        guard let current = control.read(), current > 0 || steps > 0 else { return }
        let now = ProcessInfo.processInfo.systemUptime
        control.write(steppers[level, default: LevelStepper()].next(from: current, steps: steps, size: size, now: now))
    }
}

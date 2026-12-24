import AppKit

@MainActor
final class SystemCommands {
    private typealias NotifyDock = @convention(c) (CFString, Int32) -> Void
    private typealias Lock = @convention(c) () -> Void

    private let notifyDock = DynamicImage(
        path: "/System/Library/Frameworks/ApplicationServices.framework/ApplicationServices"
    )?.function("CoreDockSendNotification", as: NotifyDock.self)
    private let lock = DynamicImage(privateFramework: "login")?.function("SACLockScreenImmediate", as: Lock.self)
    private var running: Set<Process> = []
    private var displaySleep: Task<Void, Never>?

    func send(_ command: DockCommand) -> Bool {
        guard let notifyDock else { return false }
        notifyDock(command.rawValue as CFString, 0)
        return true
    }

    func lockScreen() -> Bool {
        guard let lock else { return false }
        lock()
        return true
    }

    func sleepDisplay() {
        displaySleep?.cancel()
        displaySleep = Task { [weak self] in
            let modifiers: CGEventFlags = [.maskCommand, .maskAlternate, .maskControl, .maskShift, .maskSecondaryFn]
            for _ in 0..<50 where !CGEventSource.flagsState(.hidSystemState).isDisjoint(with: modifiers) {
                try? await Task.sleep(for: .milliseconds(100))
            }
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            self?.launch("/usr/bin/pmset", ["displaysleepnow"])
        }
    }

    func runShortcut(_ arguments: [String]) {
        launch("/usr/bin/shortcuts", arguments)
    }

    private func launch(_ path: String, _ arguments: [String]) {
        guard running.count < 8 else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { [weak self] process in
            DispatchQueue.main.async { MainActor.assumeIsolated { _ = self?.running.remove(process) } }
        }
        running.insert(process)
        do { try process.run() } catch { running.remove(process) }
    }
}

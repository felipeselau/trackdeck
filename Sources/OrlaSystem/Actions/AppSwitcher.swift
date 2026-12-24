import AppKit

struct AppCycle {
    static let memory: TimeInterval = 1.5

    private var order: [pid_t] = []
    private var index = 0
    private var changed = -TimeInterval.infinity

    mutating func target(steps: Int, recency: [pid_t], now: TimeInterval) -> pid_t? {
        guard recency.count > 1 else { return nil }
        if now - changed > Self.memory || Set(order) != Set(recency) {
            order = recency
            index = 0
        }
        changed = now
        index = ((index + steps) % order.count + order.count) % order.count
        return order[index]
    }
}

@MainActor
final class AppSwitcher {
    private var recency: [pid_t]
    private var cycle = AppCycle()
    private var observer: NSObjectProtocol?

    init() {
        recency = Self.windowOrder()
        observer = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            guard let pid = app?.processIdentifier else { return }
            MainActor.assumeIsolated { self?.promote(pid) }
        }
    }

    deinit {
        if let observer { NSWorkspace.shared.notificationCenter.removeObserver(observer) }
    }

    func step(by steps: Int) {
        activate(cycle.target(steps: steps, recency: current(), now: ProcessInfo.processInfo.systemUptime))
    }

    func returnToLast() {
        activate(current().dropFirst().first)
    }

    private func promote(_ pid: pid_t) {
        recency.removeAll { $0 == pid }
        recency.insert(pid, at: 0)
    }

    private func current() -> [pid_t] {
        if let front = NSWorkspace.shared.frontmostApplication?.processIdentifier, recency.first != front { promote(front) }
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated }
            .map(\.processIdentifier)
        let known = recency.filter(running.contains)
        recency = known + running.filter { !known.contains($0) }
        return recency
    }

    private func activate(_ pid: pid_t?) {
        guard let pid, let app = NSRunningApplication(processIdentifier: pid) else { return }
        if app.isHidden { app.unhide() }
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, 0.25)
        let status = AXUIElementSetAttributeValue(element, kAXFrontmostAttribute as CFString, kCFBooleanTrue)
        if status != .success { app.activate() }
    }

    private static func windowOrder() -> [pid_t] {
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
        var order: [pid_t] = []
        for window in windows as? [[String: Any]] ?? [] {
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, !order.contains(pid) else { continue }
            order.append(pid)
        }
        return order
    }
}

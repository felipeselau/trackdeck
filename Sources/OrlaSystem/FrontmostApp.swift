import AppKit

@MainActor
public final class FrontmostApp {
    public private(set) var bundleID: String?
    public var onChange: ((String?) -> Void)?
    private var observation: NSKeyValueObservation?

    public init() {
        bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        observation = NSWorkspace.shared.observe(\.frontmostApplication, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    private func refresh() {
        let current = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        guard current != bundleID else { return }
        bundleID = current
        onChange?(current)
    }
}

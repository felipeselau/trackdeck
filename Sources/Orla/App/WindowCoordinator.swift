import AppKit
import SwiftUI

@MainActor
final class WindowCoordinator: NSObject, NSWindowDelegate {
    private let session: PadSession
    private let model: SettingsModel
    private var settings: NSWindow?
    private var onboarding: NSWindow?
    private var navigation: SettingsNavigation?

    init(session: PadSession, model: SettingsModel) {
        self.session = session
        self.model = model
        super.init()
        session.isSettingsKey = { [weak self] in NSApplication.shared.isActive && self?.settings?.isKeyWindow == true }
    }

    func showSettings() {
        let window = settings ?? makeSettings()
        settings = window
        present(window)
    }

    func showOnboarding() {
        let window = onboarding ?? makeOnboarding()
        onboarding = window
        present(window)
    }

    func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? { model.undoManager }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        model.commitPendingEdit()
        window.makeFirstResponder(nil)
        window.contentView = nil
        if window === settings { settings = nil }
        if window === onboarding { onboarding = nil }
        session.previewLayoutID = nil
        session.mirrorsInWindow = false
        session.onStrokeCaptured = nil
        session.isRecordingKeys = false
        model.flush()
        if settings == nil, onboarding == nil { NSApp.setActivationPolicy(.accessory) }
    }

    private func makeWindow(size: NSSize, minimum: NSSize, title: String, content: some View) -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        window.contentMinSize = minimum
        window.collectionBehavior.insert(.fullScreenNone)
        window.standardWindowButton(.zoomButton)?.isEnabled = false
        window.delegate = self
        let hosting = NSHostingView(rootView: content.ignoresSafeArea())
        hosting.sizingOptions = []
        window.contentView = hosting
        window.setContentSize(size)
        window.center()
        return window
    }

    private func makeSettings() -> NSWindow {
        let navigation = navigation ?? SettingsNavigation(place: .layout(model.configuration.base.id))
        self.navigation = navigation
        let window = makeWindow(
            size: NSSize(width: 1120, height: 700), minimum: NSSize(width: 980, height: 600), title: L("Orla Settings"),
            content: SettingsRoot(session: session, model: model, navigation: navigation)
        )
        window.setFrameAutosaveName("OrlaSettings")
        return window
    }

    private func makeOnboarding() -> NSWindow {
        let view = OnboardingView(session: session, model: model, flow: OnboardingFlow()) { [weak self] in
            self?.model.setPreferences { $0.hasCompletedOnboarding = true }
            self?.onboarding?.close()
            self?.showSettings()
        }
        return makeWindow(
            size: NSSize(width: 880, height: 500), minimum: NSSize(width: 880, height: 500),
            title: L("Welcome to Orla"), content: view
        )
    }

    private func present(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        let isAppearing = !window.isVisible
        window.makeKeyAndOrderFront(nil)
        if isAppearing { DispatchQueue.main.async { window.makeFirstResponder(nil) } }
    }
}

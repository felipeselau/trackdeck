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
        window.contentViewController = nil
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

    private func makeSettings() -> NSWindow {
        let navigation = navigation ?? SettingsNavigation(place: .layout(model.configuration.base.id))
        self.navigation = navigation
        let window = AppWindow.make(
            size: NSSize(width: 1120, height: 700), minimum: NSSize(width: 980, height: 600), title: L("{app} Settings"), hasToolbar: true,
            content: SettingsRoot(session: session, model: model, navigation: navigation)
        )
        window.delegate = self
        window.setFrameAutosaveName("SettingsWindow")
        return window
    }

    private func makeOnboarding() -> NSWindow {
        let view = OnboardingView(session: session, model: model, flow: OnboardingFlow()) { [weak self] in
            self?.model.setPreferences { $0.hasCompletedOnboarding = true }
            self?.onboarding?.close()
            self?.showSettings()
        }
        let window = AppWindow.make(
            size: NSSize(width: 880, height: 500), minimum: NSSize(width: 880, height: 500),
            title: L("Welcome to {app}"), hasToolbar: false, content: view
        )
        window.delegate = self
        return window
    }

    private func present(_ window: NSWindow) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        let isAppearing = !window.isVisible
        window.makeKeyAndOrderFront(nil)
        if isAppearing { DispatchQueue.main.async { window.makeFirstResponder(nil) } }
    }
}

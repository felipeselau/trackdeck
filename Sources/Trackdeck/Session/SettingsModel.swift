import Foundation
import Observation
import TrackdeckCore

@MainActor
@Observable
final class SettingsModel {
    struct Removal: Equatable {
        var message: String
    }

    private(set) var configuration: Configuration
    private(set) var saveProblem: String?
    private(set) var removal: Removal?
    var recoveredFrom: URL?

    @ObservationIgnored let undoManager = UndoManager()
    @ObservationIgnored var onChange: ((Configuration, Configuration) -> Void)?
    @ObservationIgnored var pendingEdit: (() -> Void)?
    @ObservationIgnored private let store: ConfigurationStore?
    @ObservationIgnored private var pendingSave: Task<Void, Never>?
    @ObservationIgnored private var hasUnsavedChanges = false

    init(store: ConfigurationStore?, fallback: Configuration = .starter) {
        self.store = store
        let loaded = store?.load()
        configuration = loaded?.configuration ?? fallback
        recoveredFrom = loaded?.recoveredFrom
    }

    var preferences: Preferences { configuration.preferences }

    func edit(_ name: String, _ change: (inout Configuration) -> Void) {
        var next = configuration
        change(&next)
        guard next != configuration else { return }
        removal = nil
        let previous = configuration
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.restore(previous, name: name) }
        }
        undoManager.setActionName(name)
        apply(next)
    }

    func setPreferences(_ change: (inout Preferences) -> Void) {
        var next = configuration
        change(&next.preferences)
        guard next != configuration else { return }
        apply(next)
    }

    func remove(_ message: String, _ change: (inout Configuration) -> Void) {
        edit(message, change)
        removal = Removal(message: message)
    }

    func undoRemoval() {
        removal = nil
        undoManager.undo()
    }

    func dismissRemoval() { removal = nil }

    var isRehearsal: Bool { store == nil }

    func commitPendingEdit() {
        let edit = pendingEdit
        pendingEdit = nil
        edit?()
    }

    func flush() {
        pendingSave?.cancel()
        pendingSave = nil
        guard hasUnsavedChanges, let store else { return }
        do {
            try store.save(configuration)
            hasUnsavedChanges = false
            saveProblem = nil
        } catch {
            saveProblem = error.localizedDescription
        }
    }

    func showSaveProblem(_ text: String) { saveProblem = text }

    private func restore(_ snapshot: Configuration, name: String) {
        removal = nil
        let current = configuration
        undoManager.registerUndo(withTarget: self) { model in
            MainActor.assumeIsolated { model.restore(current, name: name) }
        }
        undoManager.setActionName(name)
        var next = snapshot
        next.preferences = configuration.preferences
        apply(next)
    }

    private func apply(_ next: Configuration) {
        let previous = configuration
        configuration = next
        hasUnsavedChanges = true
        onChange?(previous, next)
        guard store != nil else { return }
        pendingSave?.cancel()
        pendingSave = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            if !Task.isCancelled { self?.flush() }
        }
    }
}

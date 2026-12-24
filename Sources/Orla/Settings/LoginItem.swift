import Observation
import ServiceManagement

@MainActor
@Observable
final class LoginItem {
    private(set) var isOn = false
    private(set) var needsApproval = false
    private(set) var problem: String?
    @ObservationIgnored private let isRehearsal: Bool

    init(isRehearsal: Bool) { self.isRehearsal = isRehearsal }

    func refresh() {
        guard !isRehearsal else { return }
        let status = SMAppService.mainApp.status
        isOn = status == .enabled || status == .requiresApproval
        needsApproval = status == .requiresApproval
    }

    func set(_ isWanted: Bool) {
        problem = nil
        guard !isRehearsal else {
            isOn = isWanted
            return
        }
        do {
            if isWanted { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch {
            problem = L("This could not be changed. %@", error.localizedDescription)
        }
        refresh()
    }

    func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}

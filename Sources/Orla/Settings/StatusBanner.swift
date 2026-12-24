import OrlaSystem
import SwiftUI

struct StatusBanner: View {
    let session: PadSession
    let model: SettingsModel

    var body: some View {
        VStack(spacing: 0) {
            if let problem = model.saveProblem {
                row("exclamationmark.triangle", L("Your changes are not saved. %@", problem), isProblem: true) {
                    Button(L("Try Again")) { model.flush() }
                }
            }
            if let file = model.recoveredFrom {
                row("exclamationmark.triangle", L("The settings file could not be read, so Orla started fresh. The old file was kept."), isProblem: true) {
                    Button(L("Show File")) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
                    Button(L("Dismiss")) { model.recoveredFrom = nil }
                }
            }
            statusRow
        }
        .padding(.top, isShowing ? 24 : 0)
        .background(Ice.panel)
    }

    private var isShowing: Bool {
        model.saveProblem != nil || model.recoveredFrom != nil || session.status != .ready
    }

    @ViewBuilder
    private var statusRow: some View {
        switch session.status {
        case .ready: EmptyView()
        case .needsPermission:
            row(
                session.status.symbol,
                L("The pad is off in other apps until you allow %@. You can set it up and practise here.", PermissionName.current)
            ) {
                Button(L("Allow…")) {
                    Accessibility.prompt()
                    Accessibility.openSettings()
                }
            }
        case .off:
            row(session.status.symbol, L("The pad is turned off.")) {
                Button(L("Turn On")) { model.setPreferences { $0.isEnabled = true } }
            }
        case .inputUnavailable:
            row(session.status.symbol, L("macOS is not sharing key presses with Orla. Quit and open it again."), isProblem: true) {
                Button(L("Try Again")) { session.refreshAccess() }
            }
        case .noTrackpad:
            row(session.status.symbol, L("No trackpad found. Connect one, then hold your key again."), isProblem: true) { EmptyView() }
        }
    }

    private func row(
        _ symbol: String, _ text: String, isProblem: Bool = false, @ViewBuilder actions: () -> some View
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol).font(.system(size: 15, weight: .medium)).foregroundStyle(isProblem ? Ice.alert : Ice.line)
            Text(text).font(.system(size: 13)).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 12)
            actions()
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .background(Ice.panel)
        .overlay(alignment: .bottom) { Rectangle().fill(Ice.hairline).frame(height: 1) }
        .accessibilityElement(children: .contain)
    }
}

struct RemovalBar: View {
    let model: SettingsModel

    var body: some View {
        if let removal = model.removal {
            HStack(spacing: 12) {
                Text(removal.message).font(.system(size: 13)).lineLimit(1)
                Button(L("Undo")) { model.undoRemoval() }
                Button { model.dismissRemoval() } label: { Image(systemName: "xmark") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(L("Dismiss"))
            }
            .padding(.leading, 16)
            .padding(.trailing, 12)
            .padding(.vertical, 9)
            .background(Ice.sheet, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Ice.hairline))
            .shadow(color: .black.opacity(0.18), radius: 12, y: 5)
            .task(id: removal) {
                try? await Task.sleep(for: .seconds(8))
                if !Task.isCancelled { model.dismissRemoval() }
            }
        }
    }
}

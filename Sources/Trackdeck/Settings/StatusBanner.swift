import TrackdeckSystem
import SwiftUI

struct StatusBanner: View {
    let session: PadSession
    let model: SettingsModel

    var body: some View {
        VStack(spacing: 8) {
            if let problem = model.saveProblem {
                row("exclamationmark.triangle.fill", L("Your changes are not saved. %@", problem), isProblem: true) {
                    Button(L("Try Again")) { model.flush() }
                }
            }
            if let file = model.recoveredFrom {
                row("exclamationmark.triangle.fill", L("The settings file could not be read, so {app} started fresh. The old file was kept."), isProblem: true) {
                    Button(L("Show File")) { NSWorkspace.shared.activateFileViewerSelecting([file]) }
                    Button(L("Dismiss")) { model.recoveredFrom = nil }
                }
            }
            statusRow
        }
        .padding(.horizontal, 16)
        .padding(.top, isShowing ? 10 : 0)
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
                L("The pad is off in other apps until you allow %@. You can set it up and practice here.", PermissionName.current)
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
            row(session.status.symbol, L("macOS is not sharing key presses with {app}. Quit and open it again."), isProblem: true) {
                Button(L("Try Again")) { session.refreshAccess() }
            }
        case .noTrackpad:
            row(session.status.symbol, L("No trackpad found. Connect one, then hold your key again."), isProblem: true) { EmptyView() }
        }
    }

    private func row(
        _ symbol: String, _ text: String, isProblem: Bool = false, @ViewBuilder actions: () -> some View
    ) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).font(.system(size: 15, weight: .medium)).foregroundStyle(isProblem ? .red : .accentColor)
            Text(text).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 10)
            actions()
        }
        .padding(.leading, 14)
        .padding(.trailing, 10)
        .padding(.vertical, 9)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.primary.opacity(0.1)) }
        .accessibilityElement(children: .contain)
    }
}

struct RemovalBar: View {
    let model: SettingsModel

    var body: some View {
        if let removal = model.removal {
            HStack(spacing: 12) {
                Text(removal.message).lineLimit(1)
                Button(L("Undo")) { model.undoRemoval() }.buttonStyle(.borderless).fontWeight(.semibold)
                Button { model.dismissRemoval() } label: { Image(systemName: "xmark") }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(L("Dismiss"))
            }
            .padding(.leading, 18)
            .padding(.trailing, 14)
            .frame(height: 40)
            .glass(in: PieceShape())
            .padding(.bottom, 18)
            .task(id: removal) {
                try? await Task.sleep(for: .seconds(8))
                if !Task.isCancelled { model.dismissRemoval() }
            }
        }
    }
}

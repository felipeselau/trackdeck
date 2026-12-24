import AppKit
import TrackdeckCore
import SwiftUI
import UniformTypeIdentifiers

struct MouseExceptions: View {
    let model: SettingsModel
    @State private var running: [AppInfo] = []

    private var excluded: [AppInfo] {
        model.configuration.mouse.excludedApps
            .map { AppInfo(bundleID: $0, name: AppInfo.name(for: $0) ?? $0) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L("Off in these apps"))
                Spacer()
                Menu(L("Add App")) {
                    ForEach(running.filter { !model.configuration.mouse.excludedApps.contains($0.bundleID) }) { app in
                        Button(app.name) { add(app.bundleID) }
                    }
                    Divider()
                    Button(L("Choose Another App…"), action: browse)
                }
                .fixedSize()
            }
            if excluded.isEmpty {
                Text(L("Add an app where you already hold and drag these buttons, such as a drawing app."))
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            ForEach(excluded) { app in
                HStack(spacing: 8) {
                    LayoutIcon(bundleID: app.bundleID, size: 20)
                    Text(app.name).lineLimit(1)
                    Spacer()
                    Button { remove(app.bundleID) } label: { Image(systemName: "minus.circle").contentShape(Rectangle()) }
                        .buttonStyle(.borderless)
                        .help(L("Use the gestures in %@ again", app.name))
                        .accessibilityLabel(L("Use the gestures in %@ again", app.name))
                }
            }
        }
        .onAppear { running = AppInfo.running() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            running = AppInfo.running()
        }
    }

    private func add(_ id: String) { model.editMouse { $0.excludedApps.insert(id) } }
    private func remove(_ id: String) { model.editMouse { $0.excludedApps.remove(id) } }

    private func browse() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url, let app = AppInfo.at(url) else { return }
        add(app.bundleID)
    }
}

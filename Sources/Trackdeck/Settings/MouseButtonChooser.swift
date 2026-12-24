import AppKit
import TrackdeckCore
import SwiftUI

struct MouseButtonChooser: View {
    let session: PadSession
    let model: SettingsModel
    @State private var monitor: Any?
    @State private var isRecording = false

    private var mouse: MouseGestures { model.configuration.mouse }

    private var buttons: [Int] {
        MouseGestures.usualButtons + [mouse.button].compactMap { $0 }.filter { !MouseGestures.usualButtons.contains($0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Picker(L("Mouse button to hold"), selection: Binding { mouse.button } set: { choose($0) }) {
                    ForEach(buttons, id: \.self) { Text(MouseGestures.title(ofButton: $0)).tag(Int?.some($0)) }
                    Divider()
                    Text(L("None")).tag(Int?.none)
                }
                .disabled(isRecording)
                Button(isRecording ? L("Cancel") : L("Find Button…")) { isRecording ? stop() : record() }.fixedSize()
            }
            if isRecording {
                Note(text: L("Keep the pointer over this window and press the button. If nothing happens, another app is using that button."))
            }
        }
        .onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    private func choose(_ button: Int?) { model.editMouse { $0.choose(button: button) } }

    private func record() {
        isRecording = true
        session.isRecordingKeys = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .otherMouseDown) { event in
            guard MouseGestures.buttons.contains(event.buttonNumber) else { return event }
            choose(event.buttonNumber)
            stop()
            return nil
        }
    }

    private func stop() {
        guard isRecording else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
        session.isRecordingKeys = false
    }
}

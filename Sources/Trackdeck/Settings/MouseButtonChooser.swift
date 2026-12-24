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
        MouseGestures.usualButtons + mouse.buttons.subtracting(MouseGestures.usualButtons).sorted()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Buttons to hold"))
            LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], spacing: 6) {
                ForEach(buttons, id: \.self) { button in
                    Toggle(MouseGestures.title(ofButton: button), isOn: Binding { mouse.buttons.contains(button) } set: { set(button, $0) })
                }
            }
            .disabled(isRecording)
            HStack(spacing: 10) {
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

    private func set(_ button: Int, _ isOn: Bool) {
        model.editMouse { if isOn { $0.buttons.insert(button) } else { $0.buttons.remove(button) } }
    }

    private func record() {
        isRecording = true
        session.isRecordingKeys = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .otherMouseDown) { event in
            guard MouseGestures.usableButtons.contains(event.buttonNumber) else { return event }
            set(event.buttonNumber, true)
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

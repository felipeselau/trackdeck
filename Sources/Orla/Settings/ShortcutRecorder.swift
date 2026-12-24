import AppKit
import OrlaCore
import SwiftUI

struct ShortcutRecorder: View {
    let combo: KeyCombo
    let session: PadSession
    let record: (KeyCombo) -> Void
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: 8) {
            Button(action: toggle) {
                Text(title)
                    .font(.system(size: 13, weight: isRecording ? .regular : .semibold))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, minHeight: 20)
            }
            .accessibilityLabel(L("Keyboard shortcut"))
            .accessibilityValue(title)
            if isRecording { Button(L("Cancel"), action: stop) }
        }
        .onDisappear(perform: stop)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    private var title: String {
        if isRecording { return L("Press the keys now") }
        return combo.display.isEmpty ? L("Record Shortcut") : combo.display
    }

    private func toggle() { isRecording ? stop() : start() }

    private func start() {
        isRecording = true
        session.isRecordingKeys = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            record(KeyCombo(event))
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

extension KeyCombo {
    init(_ event: NSEvent) {
        let named = KeyCombo.namedKeys[event.keyCode]
        var modifiers = KeyModifiers()
        let flags = event.modifierFlags
        if flags.contains(.command) { modifiers.insert(.command) }
        if flags.contains(.option) { modifiers.insert(.option) }
        if flags.contains(.control) { modifiers.insert(.control) }
        if flags.contains(.shift) { modifiers.insert(.shift) }
        if flags.contains(.function), named == nil { modifiers.insert(.function) }
        let typed = event.characters(byApplyingModifiers: [])?.uppercased() ?? "?"
        self.init(keyCode: event.keyCode, modifiers: modifiers, label: named ?? typed)
    }

    private static let namedKeys: [UInt16: String] = [
        36: "↩", 48: "⇥", 49: "Space", 51: "⌫", 53: "⎋", 76: "⌤", 117: "⌦",
        115: "↖", 119: "↘", 116: "⇞", 121: "⇟", 123: "←", 124: "→", 125: "↓", 126: "↑",
        122: "F1", 120: "F2", 99: "F3", 118: "F4", 96: "F5", 97: "F6", 98: "F7", 100: "F8",
        101: "F9", 109: "F10", 103: "F11", 111: "F12", 105: "F13", 107: "F14", 113: "F15",
    ]
}

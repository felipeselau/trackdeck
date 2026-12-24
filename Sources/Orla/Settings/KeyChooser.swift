import AppKit
import OrlaCore
import SwiftUI

struct KeyChooser: View {
    let session: PadSession
    let model: SettingsModel
    @State private var held: Set<ActivationKey> = []
    @State private var monitor: Any?

    private var keys: Set<ActivationKey> { model.preferences.activationKeys }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                key(.leftShift, width: 112)
                Spacer(minLength: 0)
                key(.rightShift, width: 112)
            }
            HStack(spacing: 6) {
                key(.function, width: 44)
                key(.leftControl, width: 44)
                key(.leftOption, width: 44)
                key(.leftCommand, width: 54)
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Ice.hairline)
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
                key(.rightCommand, width: 54)
                key(.rightOption, width: 44)
                if keys.contains(.rightControl) { key(.rightControl, width: 44) }
            }
            .frame(height: 44)
            Text(summary).font(.system(size: 12)).softText().fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 480)
        .onAppear(perform: listen)
        .onDisappear {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }
    }

    private var summary: String {
        let usual: Set<ActivationKey> = [.leftCommand, .leftShift, .rightShift, .anyCommand, .anyShift]
        if keys.count == 1, !keys.isDisjoint(with: usual) {
            return L("Hold %@. You use this key a lot, so the pad may appear when you did not mean it.", keys.title)
        }
        return keys.count == 1
            ? L("Hold %@. Click another key to ask for both together.", keys.title)
            : L("Hold %@ together.", keys.title)
    }

    private func key(_ key: ActivationKey, width: CGFloat) -> some View {
        let isOn = keys.contains(key) || key.either.map(keys.contains) == true
        let isHeld = held.contains(key)
        return Button { toggle(key) } label: {
            Text(key.glyph)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(isHeld ? Ice.onLive : isOn ? Ice.onLine : Ice.ink)
                .frame(width: width, height: 44)
                .background(isHeld ? Ice.live : isOn ? Ice.line : Ice.sheet, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isOn ? Ice.line : Ice.hairline))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(key.title)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func toggle(_ key: ActivationKey) {
        model.setPreferences { preferences in
            var next = preferences.activationKeys
            if let either = key.either, next.contains(either) {
                next.remove(either)
                next.insert(key)
            } else if next.contains(key) {
                guard next.count > 1 else { return }
                next.remove(key)
            } else {
                next.insert(key)
            }
            preferences.activationKeys = next
        }
    }

    private func listen() {
        guard monitor == nil else { return }
        monitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { event in
            held = event.heldActivationKeys
            return event
        }
    }
}

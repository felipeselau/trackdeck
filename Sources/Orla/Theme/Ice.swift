import AppKit
import SwiftUI

enum Ice {
    nonisolated(unsafe) static var forcesContrast = false

    private static var showsMoreContrast: Bool {
        forcesContrast || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast
    }

    static let ground = tone(0xD6E3EA, 0x0E1B26, 0xE4EEF3, 0x060D13)
    static let sidebar = tone(0xC4D6E1, 0x0A151E, 0xD2E1EA, 0x000000)
    static let panel = tone(0xE8F1F5, 0x142533, 0xF4F9FB, 0x0C1720)
    static let sheet = tone(0xF8FCFE, 0x1C3345, 0xFFFFFF, 0x101E29)
    static let ink = tone(0x0E2438, 0xE8F2F7, 0x000000, 0xFFFFFF)
    static let softInk = tone(0x3C566A, 0xA3BBCA, 0x1B3042, 0xD6E6EF)
    static let line = tone(0x1E50C8, 0x7FB0FF, 0x0A2F92, 0xB5D2FF)
    static let onLine = tone(0xFFFFFF, 0x08131C, 0xFFFFFF, 0x000000)
    static let control = tone(0x1E50C8, 0x3672DC, 0x0A2F92, 0x2F67CC)
    static let live = tone(0xFFC21A, 0xFFCB3D, 0xFFB300, 0xFFD968)
    static let onLive = tone(0x1B1500, 0x1B1500, 0x000000, 0x000000)
    static let alert = tone(0xB9112D, 0xFF8291, 0x8A0019, 0xFFB0B9)
    static let hairline = tone(0xA9C1CF, 0x2C475A, 0x4A6679, 0x8FAABB)

    private static func tone(_ light: UInt32, _ dark: UInt32, _ lightContrast: UInt32, _ darkContrast: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let names: [NSAppearance.Name] = [
                .aqua, .darkAqua, .accessibilityHighContrastAqua, .accessibilityHighContrastDarkAqua,
            ]
            let match = appearance.bestMatch(from: names)
            let isDark = match == .darkAqua || match == .accessibilityHighContrastDarkAqua
            if showsMoreContrast || match == .accessibilityHighContrastAqua || match == .accessibilityHighContrastDarkAqua {
                return NSColor(hex: isDark ? darkContrast : lightContrast)
            }
            return NSColor(hex: isDark ? dark : light)
        })
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

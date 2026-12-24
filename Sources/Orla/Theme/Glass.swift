import AppKit
import SwiftUI

enum GlassTone { case plain, accent }

enum GlassSupport {
    static let usesMaterial = UserDefaults.standard.bool(forKey: "materialFallback")
}

private struct FloatsOverDesktop: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    var floatsOverDesktop: Bool {
        get { self[FloatsOverDesktop.self] }
        set { self[FloatsOverDesktop.self] = newValue }
    }
}

struct GlassGroup<Content: View>: View {
    var spacing: CGFloat = 0
    @ViewBuilder let content: Content

    var body: some View {
        if #available(macOS 26, *), !GlassSupport.usesMaterial {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

extension View {
    @ViewBuilder
    func glass(_ tone: GlassTone = .plain, in shape: some InsettableShape) -> some View {
        if #available(macOS 26, *), !GlassSupport.usesMaterial {
            overlay { GlassRim(shape: shape) }.glassEffect(tone == .accent ? .regular.tint(.accentColor) : .regular, in: shape)
        } else {
            modifier(MaterialPiece(tone: tone, shape: shape))
        }
    }

    @ViewBuilder
    func continuesUnderSidebars() -> some View {
        if #available(macOS 26, *) { backgroundExtensionEffect() } else { self }
    }
}

private struct GlassRim<Outline: InsettableShape>: View {
    let shape: Outline
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        shape.strokeBorder(rim, lineWidth: 1).allowsHitTesting(false)
    }

    private var rim: Color {
        if contrast == .increased { return .veil }
        return scheme == .dark ? .clear : .black.opacity(0.1)
    }
}

private struct MaterialPiece<Outline: InsettableShape>: ViewModifier {
    let tone: GlassTone
    let shape: Outline
    @Environment(\.floatsOverDesktop) private var floatsOverDesktop
    @Environment(\.accessibilityReduceTransparency) private var reducesTransparency
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content
            .background { ground.clipShape(shape) }
            .overlay { shape.strokeBorder(rim, lineWidth: 1).allowsHitTesting(false) }
            .shadow(color: .black.opacity(scheme == .dark ? 0.32 : 0.14), radius: 8, y: 3)
    }

    @ViewBuilder
    private var ground: some View {
        if tone == .accent {
            Color.accentColor
        } else if reducesTransparency || contrast == .increased {
            Color(nsColor: .windowBackgroundColor)
        } else if floatsOverDesktop {
            DesktopBlur()
        } else {
            Rectangle().fill(.regularMaterial)
        }
    }

    private var rim: Color {
        if contrast == .increased { return .primary }
        return .white.opacity(scheme == .dark ? 0.2 : 0.65)
    }
}

private struct DesktopBlur: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

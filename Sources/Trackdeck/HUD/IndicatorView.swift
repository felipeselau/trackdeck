import TrackdeckCore
import SwiftUI

struct IndicatorView: View {
    let live: PadLive
    let style: IndicatorStyle

    static let margin: CGFloat = 28

    static func size(for style: IndicatorStyle, surface: PadSurface) -> CGSize {
        let glass = style == .minimal ? CGSize(width: 300, height: 56) : CGSize(width: 324, height: 324 / surface.ratio)
        return CGSize(width: glass.width + margin * 2, height: glass.height + margin * 2)
    }

    var body: some View {
        Group {
            if style == .minimal {
                IndicatorLine(live: live)
            } else if live.source == .mouse {
                MouseFace(mouse: live.mouse, live: live, detail: .symbols)
            } else {
                PadFace(layout: live.layout, live: live, detail: .symbols)
            }
        }
        .padding(Self.margin)
        .environment(\.floatsOverDesktop, true)
        .environment(\.controlActiveState, .key)
        .accessibilityHidden(true)
        .background { IndicatorVoice(live: live) }
    }
}

private struct IndicatorVoice: View {
    let live: PadLive

    var body: some View {
        let caption = live.caption
        Color.clear
            .accessibilityElement()
            .accessibilityLabel(caption.title)
            .accessibilityValue(caption.value ?? "")
    }
}

struct IndicatorLine: View {
    let live: PadLive

    private var isFired: Bool {
        if case .dragged = live.outcome { return true }
        return live.firedButton != nil
    }

    var body: some View {
        HStack(spacing: 12) {
            leading.frame(width: live.stroke.count > 1 ? 52 : 24)
            VStack(alignment: .leading, spacing: 6) {
                CaptionLine(caption: caption, showsSymbol: false)
                if case .slider = live.zone { LevelBar(level: live.level, position: live.position) }
            }
        }
        .padding(.leading, 18)
        .padding(.trailing, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .glass(in: PieceShape())
    }

    @ViewBuilder
    private var leading: some View {
        if live.stroke.count > 1 {
            FittedStroke(live: live).frame(height: 40)
        } else {
            Image(systemName: isFired ? "checkmark.circle.fill" : live.caption.symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isFired ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.primary))
        }
    }

    private var caption: PadCaption {
        var caption = live.caption
        if case .matched = live.outcome { caption.value = nil }
        return caption
    }
}

struct CaptionLine: View {
    let caption: PadCaption
    var showsSymbol = true

    var body: some View {
        HStack(spacing: 8) {
            if showsSymbol {
                Image(systemName: caption.symbol).foregroundStyle(caption.isProblem ? AnyShapeStyle(.red) : AnyShapeStyle(.primary)).frame(width: 20)
            }
            Text(caption.title).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 8)
            if let value = caption.value {
                Text(value).monospacedDigit().lineLimit(1).layoutPriority(1)
            }
        }
        .font(.system(size: 13, weight: .semibold))
        .frame(height: 16)
    }
}

struct LevelBar: View {
    let level: Double?
    let position: Double

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(Color.veil.opacity(0.18))
            if let level {
                Capsule().fill(Color.accentColor).frame(width: max(6, proxy.size.width * min(1, level)))
            } else {
                let mark: CGFloat = 28
                Capsule().fill(Color.accentColor).frame(width: mark)
                    .offset(x: (proxy.size.width - mark) * min(1, max(0, position)))
            }
        }
        .frame(height: 6)
    }
}

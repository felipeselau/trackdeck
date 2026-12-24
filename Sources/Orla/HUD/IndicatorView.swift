import OrlaCore
import SwiftUI

struct IndicatorView: View {
    let live: PadLive
    let style: IndicatorStyle

    static func size(for style: IndicatorStyle, surface: PadSurface) -> CGSize {
        style == .minimal ? CGSize(width: 340, height: 60) : CGSize(width: 300, height: 268 / surface.ratio + 60)
    }

    var body: some View {
        Group {
            if style == .minimal { minimal } else { full }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(IndicatorGround(corner: style == .minimal ? 14 : 20))
        .accessibilityElement()
        .accessibilityLabel(live.caption.title)
        .accessibilityValue(live.caption.value ?? "")
    }

    private var full: some View {
        VStack(spacing: 10) {
            PadFace(layout: live.layout, live: live, detail: .symbols)
                .aspectRatio(live.surface.ratio, contentMode: .fit)
            CaptionLine(caption: live.caption)
        }
        .padding(16)
    }

    private enum ChipState { case live, done }

    private var chipState: ChipState? {
        if live.firedButton != nil { return .done }
        switch live.zone {
        case .button, .slider: return .live
        default: return nil
        }
    }

    private var lineCaption: PadCaption {
        var caption = live.caption
        if case .matched = live.outcome { caption.value = nil }
        return caption
    }

    private var minimal: some View {
        HStack(spacing: 12) {
            if live.stroke.count > 1 {
                LiveStroke(live: live, isFitted: true).frame(width: 60, height: 44)
            }
            if let state = chipState { SymbolChip(symbol: live.caption.symbol, isDone: state == .done) }
            VStack(spacing: 7) {
                CaptionLine(caption: lineCaption, showsSymbol: chipState == nil)
                if let level = live.level {
                    LevelBar(level: level)
                } else if case .slider = live.zone {
                    PositionBar(position: live.position)
                }
            }
        }
        .padding(.horizontal, 16)
    }
}

struct CaptionLine: View {
    let caption: PadCaption
    var showsSymbol = true

    var body: some View {
        HStack(spacing: 8) {
            if showsSymbol { Image(systemName: caption.symbol).frame(width: 20) }
            Text(caption.title).lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 8)
            if let value = caption.value {
                Text(value).monospacedDigit().lineLimit(1).layoutPriority(1)
            }
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(caption.isProblem ? Ice.alert : Ice.ink)
        .frame(height: 18)
    }
}

struct LevelBar: View {
    let level: Double

    var body: some View {
        GeometryReader { proxy in
            Rectangle().fill(Ice.live).frame(width: max(0, proxy.size.width * level))
        }
        .frame(height: 7)
        .background(Ice.sheet)
        .clipShape(RoundedRectangle(cornerRadius: 3.5))
        .overlay(RoundedRectangle(cornerRadius: 3.5).strokeBorder(Ice.line, lineWidth: 1))
    }
}

struct PositionBar: View {
    let position: Double

    var body: some View {
        GeometryReader { proxy in
            let mark: CGFloat = 26
            Rectangle().fill(Ice.live).frame(width: mark)
                .offset(x: (proxy.size.width - mark) * min(1, max(0, position)))
        }
        .frame(height: 7)
        .background(Ice.sheet)
        .clipShape(RoundedRectangle(cornerRadius: 3.5))
        .overlay(RoundedRectangle(cornerRadius: 3.5).strokeBorder(Ice.line, lineWidth: 1))
    }
}

struct SymbolChip: View {
    let symbol: String
    let isDone: Bool

    var body: some View {
        Image(systemName: isDone ? "checkmark" : symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(isDone ? Ice.onLine : Ice.onLive)
            .frame(width: 38, height: 34)
            .background(isDone ? Ice.line : Ice.live, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

struct IndicatorGround: ViewModifier {
    let corner: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reducesTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        content
            .background(Ice.ground.opacity(reducesTransparency || contrast == .increased ? 1 : 0.94), in: shape)
            .overlay(shape.strokeBorder(contrast == .increased ? Ice.ink : Ice.hairline))
    }
}

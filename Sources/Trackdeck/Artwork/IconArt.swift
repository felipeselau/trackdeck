import CoreGraphics

@MainActor
enum ZonesIcon {
    static func draw(_ brush: IconBrush) {
        typealias Brush = IconBrush
        brush.gradient(
            [Brush.color(0x2B57B0), Brush.color(0x122C66), Brush.color(0x070F28)],
            from: CGPoint(x: 340, y: 924), to: CGPoint(x: 660, y: 100)
        )
        brush.glow(Brush.color(0x6FA8FF, 0.55), at: CGPoint(x: 300, y: 920), radius: 560)
        let shade = Brush.color(0x020716, 0.55)
        let clear = [Brush.color(0xFFFFFF, 0.3), Brush.color(0xFFFFFF, 0.14)]

        let slider = Brush.capsule(CGRect(x: 214, y: 224, width: 172, height: 576))
        brush.glass(slider, tint: clear, shade: shade)
        brush.clipped(to: slider) {
            let level = Brush.rounded(CGRect(x: 214, y: 100, width: 172, height: 470), 0)
            brush.clipped(to: level) {
                brush.gradient(
                    [Brush.color(0x6CC0FF), Brush.color(0x0A74FF)],
                    from: CGPoint(x: 300, y: 570), to: CGPoint(x: 300, y: 224)
                )
            }
        }
        if !brush.isSmall { brush.rim(slider, width: 5, top: 0.8, bottom: 0.4) }

        let buttons = brush.isSmall ? [CGRect(x: 446, y: 640, width: 354, height: 160)] : [446.0, 638.0].map {
            CGRect(x: $0, y: 638, width: 162, height: 162)
        }
        for button in buttons {
            brush.glass(
                Brush.capsule(button), tint: [Brush.color(0xFFFFFF, 0.78), Brush.color(0xFFFFFF, 0.36)], shade: shade
            )
        }
        brush.glass(
            Brush.rounded(CGRect(x: 446, y: 224, width: 354, height: 356), 86),
            tint: [Brush.color(0xFFFFFF, 0.98), Brush.color(0xDCE9FF, 0.88)], shade: shade
        )
    }
}

@MainActor
enum TouchIcon {
    static func draw(_ brush: IconBrush) {
        typealias Brush = IconBrush
        brush.gradient(
            [Brush.color(0xFFE486), Brush.color(0xFFB92E), Brush.color(0xF08A00)],
            from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 100)
        )
        let shade = Brush.color(0x6B3000, 0.4)
        let pane = Brush.rounded(CGRect(x: 196, y: 330, width: 632, height: 408), 96)
        brush.glass(pane, tint: [Brush.color(0xFFFFFF, 0.72), Brush.color(0xFFFFFF, 0.38)], shade: shade)

        let context = brush.context
        context.saveGState()
        context.translateBy(x: 520, y: 540)
        context.rotate(by: 0.62)
        let finger = CGMutablePath()
        finger.addPath(Brush.capsule(CGRect(x: -118, y: -640, width: 236, height: 760)))
        brush.glass(finger, tint: [Brush.color(0x1470FF, 0.9), Brush.color(0x0A46D6, 0.8)], shade: Brush.color(0x4A2400, 0.5), drop: 22)
        brush.glass(
            Brush.capsule(CGRect(x: -70, y: -118, width: 140, height: 196)),
            tint: [Brush.color(0xFFFFFF, 0.95), Brush.color(0xDCEBFF, 0.8)], shade: Brush.color(0x021F6B, 0.4), drop: 8
        )
        context.restoreGState()
    }
}

@MainActor
enum FadersIcon {
    static func draw(_ brush: IconBrush) {
        typealias Brush = IconBrush
        brush.gradient(
            [Brush.color(0x7CCBFF), Brush.color(0x2F86EE), Brush.color(0x1647B0)],
            from: CGPoint(x: 512, y: 924), to: CGPoint(x: 512, y: 100)
        )
        let shade = Brush.color(0x06205C, 0.42)
        let knobs: [(x: CGFloat, y: CGFloat)] = [(276, 520), (512, 330), (748, 640)]
        for knob in knobs {
            let track = CGRect(x: knob.x - 48, y: 214, width: 96, height: 596)
            brush.glass(Brush.capsule(track), tint: [Brush.color(0xFFFFFF, 0.5), Brush.color(0xFFFFFF, 0.24)], shade: shade)
        }
        for (index, knob) in knobs.enumerated() {
            let cap = Brush.rounded(CGRect(x: knob.x - 98, y: knob.y - 66, width: 196, height: 132), 56)
            let tint = index == 1
                ? [Brush.color(0xFFE27A), Brush.color(0xFFB21E)] : [Brush.color(0xFFFFFF), Brush.color(0xE3F0FF, 0.94)]
            brush.glass(cap, tint: tint, shade: shade, drop: 20)
        }
    }
}

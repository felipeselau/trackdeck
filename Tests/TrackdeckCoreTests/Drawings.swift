import Foundation
@testable import TrackdeckCore

struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 &+ 0x1234_5678_9ABC_DEF1 }
    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

enum Drawing: String, CaseIterable, Sendable {
    case circle, tick, zed, right, up, down, spiral, corner, triangle, square, wave

    var outline: [(Double, Double)] {
        switch self {
        case .circle: Self.curve(60) { t in (sin(t * 2 * .pi) / 2, cos(t * 2 * .pi) / 2) }
        case .tick: [(-0.4, 0.05), (-0.15, -0.35), (0.45, 0.45)]
        case .zed: [(-0.4, 0.45), (0.4, 0.45), (-0.4, -0.45), (0.4, -0.45)]
        case .right: [(-0.5, 0), (0.5, 0)]
        case .up: [(0, -0.5), (0, 0.5)]
        case .down: [(0, 0.5), (0, -0.5)]
        case .spiral: Self.curve(120) { t in
            let radius = 0.05 + 0.45 * t
            return (radius * sin(t * 5 * .pi), radius * cos(t * 5 * .pi))
        }
        case .corner: [(-0.35, 0.45), (-0.35, -0.45), (0.35, -0.45)]
        case .triangle: [(0, 0.45), (0.5, -0.4), (-0.5, -0.4), (0, 0.45)]
        case .square: [(-0.45, 0.45), (0.45, 0.45), (0.45, -0.45), (-0.45, -0.45), (-0.45, 0.45)]
        case .wave: Self.curve(60) { t in (t - 0.5, 0.25 * sin(t * 2 * .pi)) }
        }
    }

    static func curve(_ count: Int, _ point: (Double) -> (Double, Double)) -> [(Double, Double)] {
        (0...count).map { point(Double($0) / Double(count)) }
    }

    func stroke(
        size: Double = 35, center: (Double, Double) = (65, 40), rotation: Double = 0, stretch: Double = 1,
        noise: Double = 0, surface: PadSurface = .builtIn, using random: inout SeededGenerator
    ) -> Stroke {
        let angle = rotation * .pi / 180
        let placed = outline.map { x, y -> (Double, Double) in
            let (sx, sy) = (x * size * stretch, y * size)
            return (center.0 + sx * cos(angle) - sy * sin(angle), center.1 + sx * sin(angle) + sy * cos(angle))
        }
        return Self.draw(placed, wobble: noise * size, surface: surface, using: &random)
    }

    func handDrawn(using random: inout SeededGenerator) -> Stroke {
        stroke(
            size: .random(in: 18...50, using: &random),
            center: (.random(in: 45...85, using: &random), .random(in: 30...50, using: &random)),
            rotation: .random(in: -8...8, using: &random),
            stretch: .random(in: 0.88...1.14, using: &random),
            noise: 0.025, using: &random
        )
    }

    func binding(using random: inout SeededGenerator) -> ShapeBinding {
        ShapeBinding(name: rawValue, samples: (0..<3).map { _ in handDrawn(using: &random) }, action: .none)
    }

    static func scribble(using random: inout SeededGenerator) -> Stroke {
        let corners = (0..<Int.random(in: 6...14, using: &random)).map { _ in
            (Double.random(in: 25...105, using: &random), Double.random(in: 15...65, using: &random))
        }
        return draw(corners, wobble: 1.5, surface: .builtIn, using: &random)
    }

    static func wander(using random: inout SeededGenerator) -> Stroke {
        var heading = Double.random(in: 0...(2 * .pi), using: &random)
        var turning = 0.0
        var point = (65.0, 40.0)
        let points = (0..<Int.random(in: 60...160, using: &random)).map { _ -> (Double, Double) in
            turning = turning * 0.9 + .random(in: -0.22...0.22, using: &random)
            heading += turning
            point = (point.0 + cos(heading), point.1 + sin(heading))
            return point
        }
        return draw(points, wobble: 0.4, surface: .builtIn, using: &random)
    }

    private static func draw(
        _ corners: [(Double, Double)], wobble: Double, surface: PadSurface, using random: inout SeededGenerator
    ) -> Stroke {
        let phases = (0..<4).map { _ in Double.random(in: 0...(2 * .pi), using: &random) }
        var points: [PadPoint] = []
        var travelled = 0.0
        for (a, b) in zip(corners, corners.dropFirst()) {
            let length = hypot(b.0 - a.0, b.1 - a.1)
            var along = 0.0
            while along < length {
                let t = along / length
                let s = travelled + along
                let dx = wobble * 0.7 * (sin(s * 0.21 + phases[0]) + 0.5 * sin(s * 0.5 + phases[1]))
                let dy = wobble * 0.7 * (sin(s * 0.19 + phases[2]) + 0.5 * sin(s * 0.47 + phases[3]))
                points.append(PadPoint(
                    x: (a.0 + (b.0 - a.0) * t + dx) / surface.width,
                    y: (a.1 + (b.1 - a.1) * t + dy) / surface.height
                ))
                along += .random(in: 0.5...1.8, using: &random)
            }
            travelled += length
        }
        return Stroke(points: points)
    }
}

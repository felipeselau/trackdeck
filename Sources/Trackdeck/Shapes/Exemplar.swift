import Foundation
import TrackdeckCore

enum Exemplar {
    static let loops = drifting { angle in (sin(angle), sin(angle) * cos(angle)) }

    @MainActor
    static var shapes: [ShapeBinding] {
        [
            ShapeBinding(name: L("Infinity"), samples: loops, action: .system(.showDesktop)),
            ShapeBinding(name: L("Circle"), samples: drifting { (sin($0), cos($0)) }, action: .system(.mute)),
            ShapeBinding(name: L("Arrow"), samples: corners([(0.3, 0.7), (0.62, 0.45), (0.3, 0.22)]), action: .system(.nextTab)),
            ShapeBinding(
                name: L("Letter M"), samples: corners([(0.35, 0.2), (0.4, 0.7), (0.5, 0.35), (0.6, 0.7), (0.65, 0.2)]),
                action: .system(.missionControl)
            ),
        ]
    }

    @MainActor static var tourShapes: [ShapeBinding] { Array(shapes.prefix(3)) }

    private static let drifts = [0.0, 0.035, -0.03]

    private static func drifting(_ curve: (Double) -> (Double, Double)) -> [Stroke] {
        drifts.map { drift in
            Stroke(points: (0 ... 48).map { step in
                let angle = Double(step) / 48 * 2 * .pi
                let bend = 1 + drift * sin(angle * 2 + drift * 40)
                let point = curve(angle)
                return PadPoint(
                    x: 0.5 + 0.17 * point.0 * bend + drift * 0.2,
                    y: 0.45 + 0.22 * point.1 * (1 + drift) + drift * 0.3
                )
            })
        }
    }

    private static func corners(_ corners: [(Double, Double)]) -> [Stroke] {
        drifts.map { drift in
            let points = corners.enumerated().map { index, corner in
                PadPoint(x: corner.0 + drift * (index % 2 == 0 ? 0.5 : -0.4), y: corner.1 + drift * (index % 2 == 0 ? -0.6 : 0.7))
            }
            return Stroke(points: zip(points, points.dropFirst()).flatMap { start, end in
                (0 ..< 14).map { step in
                    let part = Double(step) / 13
                    return PadPoint(x: start.x + (end.x - start.x) * part, y: start.y + (end.y - start.y) * part)
                }
            })
        }
    }
}

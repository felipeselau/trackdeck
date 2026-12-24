import Accelerate
import Foundation

public enum RecognitionResult: Equatable, Sendable {
    case match(UUID, confidence: Double)
    case ambiguous
    case none
}

public struct StrokeRecognizer: Sendable {
    private static let ambiguityMargin = 0.15
    private static let conflictLimit = 0.34

    private struct Entry: Sendable {
        let id: UUID
        let forms: [StrokeForm]
    }

    private let entries: [Entry]
    private let surface: PadSurface

    public init(shapes: [ShapeBinding], surface: PadSurface) {
        self.surface = surface
        entries = shapes.map { shape in
            Entry(id: shape.id, forms: shape.samples.compactMap { StrokeForm($0, surface: surface) })
        }
    }

    public func recognize(_ stroke: Stroke) -> RecognitionResult {
        guard let form = StrokeForm(stroke, surface: surface) else { return .none }
        var best: (id: UUID, difference: Double)?
        var runnerUp = Double.infinity
        for entry in entries {
            guard let difference = entry.forms.map(form.difference).min(), difference < 1 else { continue }
            if let current = best, current.difference <= difference {
                runnerUp = min(runnerUp, difference)
            } else {
                runnerUp = min(runnerUp, best?.difference ?? .infinity)
                best = (entry.id, difference)
            }
        }
        guard let best else { return .none }
        guard runnerUp - best.difference >= Self.ambiguityMargin else { return .ambiguous }
        return .match(best.id, confidence: 1 - best.difference / 2)
    }

    public static func conflict(
        for samples: [Stroke], among shapes: [ShapeBinding], surface: PadSurface
    ) -> ShapeBinding? {
        let forms = samples.compactMap { StrokeForm($0, surface: surface) }
        var closest: (shape: ShapeBinding, difference: Double)?
        for shape in shapes {
            let taught = shape.samples.compactMap { StrokeForm($0, surface: surface) }
            let differences = forms.flatMap { form in taught.map(form.difference) }
            guard let difference = differences.min(), difference < conflictLimit else { continue }
            if difference < closest?.difference ?? .infinity { closest = (shape, difference) }
        }
        return closest?.shape
    }

    public static func isUsable(_ stroke: Stroke, surface: PadSurface) -> Bool {
        StrokeForm(stroke, surface: surface) != nil
    }
}

private struct StrokeForm: Sendable {
    private static let count = 64
    private static let smallestSide = 8.0
    private static let positionLimit = 0.34
    private static let headingLimit = 0.22
    private static let lengthRatioLimit = 1.35
    private static let rotationLimit = 15 * Double.pi / 180
    private static let roundnessLimit = 0.35
    private static let closedGap = 0.1
    private static let startShifts = Array(stride(from: -8, through: 8, by: 2))

    private let x: [Double]
    private let y: [Double]
    private let headingX: [Double]
    private let headingY: [Double]
    private let length: Double
    private let roundness: Double
    private let isClosed: Bool

    init?(_ stroke: Stroke, surface: PadSurface) {
        guard surface.isUsable, stroke.points.count > 1,
              stroke.points.allSatisfy({ $0.x.isFinite && $0.y.isFinite }) else { return nil }
        let px = stroke.points.map { $0.x * surface.width }
        let py = stroke.points.map { $0.y * surface.height }
        guard let minX = px.min(), let maxX = px.max(), let minY = py.min(), let maxY = py.max(),
              max(maxX - minX, maxY - minY) >= Self.smallestSide else { return nil }

        var travelled = [0.0]
        for index in 1..<px.count {
            travelled.append(travelled[index - 1] + hypot(px[index] - px[index - 1], py[index] - py[index - 1]))
        }
        let total = travelled[px.count - 1]
        guard total.isFinite, total > 0 else { return nil }

        var rx: [Double] = []
        var ry: [Double] = []
        var segment = 1
        for index in 0..<Self.count {
            let target = total * Double(index) / Double(Self.count - 1)
            while segment < px.count - 1, travelled[segment] < target { segment += 1 }
            let span = travelled[segment] - travelled[segment - 1]
            let t = span > 0 ? min(max((target - travelled[segment - 1]) / span, 0), 1) : 0
            rx.append(px[segment - 1] + (px[segment] - px[segment - 1]) * t)
            ry.append(py[segment - 1] + (py[segment] - py[segment - 1]) * t)
        }

        let centerX = vDSP.mean(rx)
        let centerY = vDSP.mean(ry)
        rx = vDSP.add(-centerX, rx)
        ry = vDSP.add(-centerY, ry)
        let size = (vDSP.sumOfSquares(rx) + vDSP.sumOfSquares(ry)).squareRoot()
        guard size > 0 else { return nil }
        x = vDSP.divide(rx, size)
        y = vDSP.divide(ry, size)

        let spreadX = vDSP.sumOfSquares(x)
        let spreadY = vDSP.sumOfSquares(y)
        let tilt = vDSP.dot(x, y)
        let lean = hypot(spreadX - spreadY, 2 * tilt)
        roundness = (max(0, 1 - lean) / (1 + lean)).squareRoot()

        var hx: [Double] = []
        var hy: [Double] = []
        for index in 0..<Self.count {
            let before = max(index - 2, 0)
            let after = min(index + 2, Self.count - 1)
            let dx = rx[after] - rx[before]
            let dy = ry[after] - ry[before]
            let step = max(hypot(dx, dy), .leastNormalMagnitude) * Double(Self.count).squareRoot()
            hx.append(dx / step)
            hy.append(dy / step)
        }
        headingX = hx
        headingY = hy

        var smoothLength = 0.0
        for index in stride(from: 3, to: Self.count, by: 3) {
            smoothLength += hypot(rx[index] - rx[index - 3], ry[index] - ry[index - 3])
        }
        length = smoothLength / size
        isClosed = hypot(px[px.count - 1] - px[0], py[py.count - 1] - py[0]) < total * Self.closedGap
    }

    func difference(from other: StrokeForm) -> Double {
        guard max(length, other.length) <= Self.lengthRatioLimit * min(length, other.length),
              abs(roundness - other.roundness) <= Self.roundnessLimit else { return .infinity }
        guard isClosed, other.isClosed else { return difference(from: other, shift: 0) }
        return Self.startShifts.map { difference(from: other, shift: $0) }.min() ?? .infinity
    }

    private func difference(from other: StrokeForm, shift: Int) -> Double {
        let along = Self.dot(x, other.x, shift) + Self.dot(y, other.y, shift)
        let across = Self.dot(y, other.x, shift) - Self.dot(x, other.y, shift)
        let angle = min(max(atan2(across, along), -Self.rotationLimit), Self.rotationLimit)
        let position = max(0, 2 - 2 * (along * cos(angle) + across * sin(angle))).squareRoot()
        guard position < Self.positionLimit else { return .infinity }

        let headingAlong = Self.dot(headingX, other.headingX, shift) + Self.dot(headingY, other.headingY, shift)
        let headingAcross = Self.dot(headingY, other.headingX, shift) - Self.dot(headingX, other.headingY, shift)
        let heading = max(0, 1 - (headingAlong * cos(angle) + headingAcross * sin(angle)))
        guard heading < Self.headingLimit else { return .infinity }
        return (position / Self.positionLimit + (heading / Self.headingLimit).squareRoot()) / 2
    }

    private static func dot(_ a: [Double], _ b: [Double], _ shift: Int) -> Double {
        let start = (shift + count) % count
        return a.withUnsafeBufferPointer { a in
            b.withUnsafeBufferPointer { b in
                guard let a = a.baseAddress, let b = b.baseAddress else { return 0 }
                var head = 0.0
                var tail = 0.0
                vDSP_dotprD(a, 1, b + start, 1, &head, vDSP_Length(count - start))
                if start > 0 { vDSP_dotprD(a + count - start, 1, b, 1, &tail, vDSP_Length(start)) }
                return head + tail
            }
        }
    }
}

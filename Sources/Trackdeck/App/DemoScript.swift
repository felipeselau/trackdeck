import Foundation
import TrackdeckCore

@MainActor
final class DemoScript {
    private let session: PadSession
    private var loop: Task<Void, Never>?

    init(session: PadSession) { self.session = session }

    func play() {
        let session = session
        loop = Task {
            while !Task.isCancelled {
                session.begin()
                try? await Task.sleep(for: .seconds(8.6))
                session.end()
                try? await Task.sleep(for: .seconds(1.6))
            }
        }
    }

    func stop() { loop?.cancel() }

    static func frames(for layout: PadLayout) -> [TouchFrame] {
        var frames = [TouchFrame(time: 0, touches: [])]
        var time = 0.3
        func trace(_ points: [PadPoint], pause: Double = 0.9) {
            for point in points {
                frames.append(TouchFrame(time: time, touches: [Touch(id: 1, position: point)]))
                time += 1.0 / 60
            }
            frames.append(TouchFrame(time: time, touches: []))
            time += pause
        }
        trace(line(from: PadPoint(x: 0.05, y: 0.3), to: PadPoint(x: 0.05, y: 0.75), count: 60))
        let button = ZoneMap(layout: layout).buttonFrames().first ?? CGRect(x: 0.3, y: 0.8, width: 0.1, height: 0.1)
        let center = PadPoint(x: button.midX, y: button.midY)
        trace(line(from: center, to: center, count: 24))
        if let sample = layout.shapes.first?.samples.first { trace(sample.points) }
        trace(line(from: PadPoint(x: 0.3, y: 0.3), to: PadPoint(x: 0.62, y: 0.36), count: 30))
        return frames
    }

    static func line(from start: PadPoint, to end: PadPoint, count: Int) -> [PadPoint] {
        (0 ..< count).map { index in
            let part = Double(index) / Double(max(1, count - 1))
            return PadPoint(x: start.x + (end.x - start.x) * part, y: start.y + (end.y - start.y) * part)
        }
    }
}

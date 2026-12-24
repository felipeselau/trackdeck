import Foundation
import TrackdeckCore

@MainActor
public final class ScriptedTouchSource: TouchSource {
    public var onFrame: ((TouchFrame, PadSurface) -> Void)?
    public var onInterrupted: (() -> Void)?
    private let frames: [TouchFrame]
    private let loops: Bool
    private var playback: Task<Void, Never>?

    public init(frames: [TouchFrame], loops: Bool) {
        self.frames = frames
        self.loops = loops
    }

    deinit { playback?.cancel() }

    public func start() throws {
        guard playback == nil, let first = frames.first, let last = frames.last else { return }
        let frames = frames
        let loops = loops
        let restartPause = 0.5
        playback = Task { [weak self] in
            var offset = 0.0
            let clock = ContinuousClock()
            let began = clock.now
            repeat {
                for frame in frames {
                    let time = offset + max(0, frame.time - first.time)
                    try? await clock.sleep(until: began + .seconds(time))
                    if Task.isCancelled { return }
                    guard let self else { return }
                    if !frame.touches.isEmpty {
                        PadActivity.shared.recordTouch(at: ProcessInfo.processInfo.systemUptime, deviceID: nil)
                    }
                    onFrame?(TouchFrame(time: first.time + time, touches: frame.touches), .builtIn)
                }
                offset += max(0, last.time - first.time) + restartPause
            } while loops && self != nil
            if !Task.isCancelled { self?.playback = nil }
        }
    }

    public func stop() {
        playback?.cancel()
        playback = nil
    }
}

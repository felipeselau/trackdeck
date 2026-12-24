import TrackdeckCore

extension PadSession {
    func receive(_ frame: TouchFrame, surface: PadSurface) {
        guard live.isActive else { return }
        if live.source == .mouse, !frame.touches.isEmpty { use(.trackpad) }
        if surface != live.surface {
            live.surface = surface
            prepareEngine()
        }
        if isCapturing { return capture(frame) }
        let events = engine.handle(frame)
        holdPointer(engine.ownsPointer)
        events.forEach(handle)
    }

    private func holdPointer(_ isHeld: Bool) {
        if let monitor, monitor.isPointerHeld != isHeld { monitor.isPointerHeld = isHeld }
    }

    private func capture(_ frame: TouchFrame) {
        if frame.touches.count > 1 {
            needsLift = true
            live.stroke = []
            holdPointer(false)
            return
        }
        guard let point = frame.touches.first?.position else {
            let points = live.stroke
            live.stroke = []
            needsLift = false
            holdPointer(false)
            if points.count > 1 { onStrokeCaptured?(Stroke(points: points)) }
            return
        }
        guard !needsLift else { return }
        holdPointer(true)
        if live.stroke.last != point { live.stroke.append(point) }
    }

    private func handle(_ event: PadEvent) {
        switch event {
        case .sliderBegan(let edge, let position):
            live.clean()
            live.zone = .slider(edge)
            live.position = position
            live.level = live.layout.slider(on: edge).flatMap(activePerformer.level)
        case .sliderMoved(_, let position):
            live.position = position
        case .sliderStepped(let edge, let steps):
            slide(edge, steps)
        case .buttonHovered(let index):
            guard live.zone != .button(index) else { return }
            live.clean()
            live.zone = .button(index)
            feel()
        case .buttonFired(let index):
            fire(index)
        case .strokeBegan:
            live.clean()
            live.zone = .canvas
        case .strokeMoved(let points):
            live.stroke = points
        case .strokeEnded(let stroke):
            read(stroke)
        case .ended:
            keepLevel()
            if live.outcome == nil { live.clean() }
            live.zone = nil
        }
    }

    private func slide(_ edge: PadEdge, _ steps: Int) {
        guard let function = live.layout.slider(on: edge) else { return }
        activePerformer.step(function, by: steps)
        live.travel += steps
        live.level = activePerformer.level(of: function)
        feel()
    }

    private func keepLevel() {
        if case .slider(let edge) = live.zone { live.levels[edge] = live.level }
    }

    func readLevels() {
        for edge in PadEdge.allCases { live.levels[edge] = live.layout.slider(on: edge).flatMap(activePerformer.level) }
    }

    private func fire(_ index: Int) {
        guard live.layout.buttons.indices.contains(index) else { return }
        activePerformer.run(live.layout.buttons[index].action)
        live.outcome = .fired(index)
        feel()
    }

    private func read(_ stroke: Stroke) {
        live.stroke = stroke.points
        switch recognizer.recognize(stroke) {
        case .match(let id, _):
            guard let shape = live.layout.shapes.first(where: { $0.id == id }) else { return }
            activePerformer.run(shape.action)
            live.outcome = .matched(shape)
            feel()
        case .ambiguous: live.outcome = .ambiguous
        case .none: live.outcome = .unrecognised
        }
    }

    private func feel() {
        if model.preferences.isHapticsEnabled { tick() }
    }
}

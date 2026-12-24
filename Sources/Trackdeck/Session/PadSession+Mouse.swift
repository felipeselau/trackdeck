import Foundation
import TrackdeckCore
import TrackdeckSystem

struct ButtonPress {
    static let longest: TimeInterval = 5
    static let longestClick: TimeInterval = 0.5
    static let guideDelay = Duration.milliseconds(250)

    let button: Int
    let time: TimeInterval
    var guide: Task<Void, Never>?
    var isGuideShown = false
}

extension MouseGestures {
    var opensWithKey: Bool { isEnabled && usesActivationKey }
}

extension PadSession {
    private var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    private var isMouseWelcome: Bool { model.configuration.mouse.works(inApp: frontmost?.bundleID) }

    func shareGestureButtons() {
        monitor?.gestureButtons = isMouseWelcome && !isRecordingKeys ? model.configuration.mouse.buttons : []
    }

    func watchMouse() {
        live.mouse = model.configuration.mouse
        guard live.mouse.opensWithKey, isMouseWelcome, !isCapturing, monitor != nil else {
            live.source = .trackpad
            return
        }
        if hasTouchProblem { use(.mouse) }
        drag = DragEngine(sensitivity: live.mouse.sensitivity)
        monitor?.watchesMotion = true
    }

    func stopWatchingMouse() {
        drag = nil
        monitor?.watchesMotion = false
    }

    func use(_ source: PointerSource) {
        guard live.source != source else { return }
        live.clean()
        live.source = source
        guard mirrorsInWindow, isWindowFront() else { return }
        if source == .mouse {
            indicator?.show(live, preferences: model.preferences)
        } else {
            indicator?.hide(afterOutcome: false)
        }
    }

    func gestureButton(_ phase: GestureButtonPhase) -> Bool {
        switch phase {
        case .pressed(let button): return beginPress(button)
        case .released: endPress()
        case .cancelled: cancelPress()
        }
        return true
    }

    func mouseMoved(right dx: Double, down dy: Double) -> Bool {
        guard var engine = drag else { return false }
        if let press, now - press.time > ButtonPress.longest {
            cancelPress()
            return false
        }
        let fired = engine.move(right: dx, down: dy, at: now)
        drag = engine
        guard press != nil || engine.isDeliberate else { return false }
        use(.mouse)
        monitor?.isPointerHeld = true
        if let fired {
            run(fired)
        } else if live.heading != engine.heading {
            if engine.heading != nil { live.outcome = nil }
            live.heading = engine.heading
        }
        return true
    }

    func cancelPress() {
        guard let press else { return }
        press.guide?.cancel()
        self.press = nil
        stopWatchingMouse()
        monitor?.isPointerHeld = false
        let hadOutcome = live.outcome != nil
        live.heading = nil
        if !hadOutcome { live.clean() }
        if press.isGuideShown { indicator?.hide(afterOutcome: hadOutcome) }
    }

    private func beginPress(_ button: Int) -> Bool {
        guard isMonitoring, !live.isActive, !isRecordingKeys, isMouseWelcome else { return false }
        cancelPress()
        live.clean()
        live.source = .mouse
        live.mouse = model.configuration.mouse
        drag = DragEngine(sensitivity: live.mouse.sensitivity)
        press = ButtonPress(button: button, time: now)
        monitor?.watchesMotion = true
        monitor?.isPointerHeld = true
        press?.guide = Task { [weak self] in
            try? await Task.sleep(for: ButtonPress.guideDelay)
            if !Task.isCancelled { self?.showGuide() }
        }
        return true
    }

    private func showGuide() {
        guard press != nil, drag?.hasFired == false else { return }
        press?.isGuideShown = true
        indicator?.show(live, preferences: model.preferences)
    }

    private func endPress() {
        guard let press, let engine = drag else { return }
        let isClick = !engine.isDeliberate && now - press.time < ButtonPress.longestClick
        cancelPress()
        guard isClick else { return }
        if let action = live.mouse.click {
            activePerformer.run(action)
        } else {
            monitor?.click(press.button)
        }
    }

    private func run(_ direction: DragDirection) {
        live.heading = nil
        live.outcome = .dragged(direction)
        activePerformer.run(live.mouse[direction])
    }
}

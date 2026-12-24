import Testing
@testable import Trackdeck

@MainActor
@Suite struct OnboardingTests {
    @Test func theMouseComesLast() {
        let flow = OnboardingFlow()
        var steps = [flow.step]
        while !flow.isLast {
            flow.move(1)
            steps.append(flow.step)
        }
        #expect(steps == [.welcome, .key, .permission, .practice, .mouse])
        flow.move(1)
        #expect(flow.step == .mouse)
        flow.move(-1)
        #expect(flow.step == .practice && !flow.isLast)
    }
}

import Observation

@MainActor
@Observable
final class OnboardingFlow {
    enum Step: Int, CaseIterable { case welcome, key, permission, practice, mouse }
    var step = Step.welcome
    var isLast: Bool { step == Step.allCases.last }

    func move(_ offset: Int) {
        if let next = Step(rawValue: step.rawValue + offset) { step = next }
    }
}

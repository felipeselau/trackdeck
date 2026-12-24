import Observation

@MainActor
@Observable
final class OnboardingFlow {
    enum Step: Int, CaseIterable { case welcome, key, permission, practice }
    var step = Step.welcome

    func move(_ offset: Int) {
        if let next = Step(rawValue: step.rawValue + offset) { step = next }
    }
}

import TrackdeckCore
import TrackdeckSystem
import SwiftUI

struct OnboardingView: View {
    let session: PadSession
    let model: SettingsModel
    let flow: OnboardingFlow
    let finish: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer(minLength: 0)
                VStack(alignment: .leading, spacing: 14) {
                    Text(title)
                        .font(.system(size: 28, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(text).font(.system(size: 14)).lineSpacing(3).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    extra.padding(.top, 6)
                }
                Spacer(minLength: 0)
                footer
            }
            .padding(.horizontal, 32)
            .padding(.top, 40)
            .padding(.bottom, 24)
            .frame(width: flow.step == .key ? 560 : 370, alignment: .leading)
            ZStack {
                Backdrop()
                switch flow.step {
                case .key:
                    PadSketch(layout: model.configuration.base).frame(width: 220, height: 136)
                case .mouse:
                    MouseFace(mouse: mouse, live: session.live.source == .mouse ? session.live : nil)
                        .aspectRatio(PadSurface.builtIn.ratio, contentMode: .fit)
                        .padding(24)
                        .opacity(mouse.isEnabled ? 1 : 0.45)
                        .accessibilityElement()
                        .accessibilityLabel(L("Mouse directions"))
                default:
                    PadFace(
                        layout: model.configuration.base, live: session.live,
                        examples: flow.step == .practice ? [] : Exemplar.tourShapes
                    )
                    .aspectRatio(session.live.surface.ratio, contentMode: .fit)
                    .padding(24)
                    .accessibilityElement()
                    .accessibilityLabel(L("Drawing of your trackpad with its sliders, buttons and shape area"))
                }
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .onAppear { session.mirrorsInWindow = true }
        .onDisappear { session.mirrorsInWindow = false }
    }

    private var mouse: MouseGestures { model.configuration.mouse }
    private var isAllowed: Bool { session.status != .needsPermission }

    private var title: String {
        switch flow.step {
        case .welcome: L("Hold a key and your trackpad becomes a control pad")
        case .key: L("Which key will you hold?")
        case .permission: isAllowed ? L("{app} is allowed") : L("Let {app} see the key")
        case .practice: L("Try it now")
        case .mouse: L("Do you use a mouse?")
        }
    }

    private var text: String {
        switch flow.step {
        case .welcome:
            L("Slide along the edges. Rest on a button and lift. In the middle, draw the shapes you teach it. Let go of the key and it is a trackpad again.")
        case .key:
            L("Pick one you rarely use alone. Your shortcuts still work: the pad steps aside when you press another key.")
        case .permission where isAllowed:
            L("The pad now works in every app.")
        case .permission:
            L("macOS asks for the permission called %@. {app} uses it to notice your key and run your actions. What you type is not stored or sent.", PermissionName.current)
        case .practice:
            isAllowed
                ? L("Hold %@ and slide one finger along the edge of the trackpad. Then let go.", model.preferences.activationKeys.title)
                : L("Hold %@ and slide one finger along the edge of the trackpad. This is practice: nothing changes on your Mac until you allow %@.", model.preferences.activationKeys.title, PermissionName.current)
        case .mouse:
            isAllowed
                ? L("Hold the wheel or a side button, drag in one of four directions, and let go. A plain click still works as usual.")
                : L("Hold the wheel or a side button, drag in one of four directions, and let go. It starts working when you allow %@.", PermissionName.current)
        }
    }

    @ViewBuilder
    private var extra: some View {
        switch flow.step {
        case .welcome: EmptyView()
        case .key: KeyChooser(session: session, model: model)
        case .permission: permission
        case .practice:
            CaptionLine(caption: session.live.caption)
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .mouse:
            VStack(alignment: .leading, spacing: 10) {
                Toggle(L("Use mouse gestures"), isOn: Binding { mouse.isEnabled } set: { isOn in model.editMouse { $0.isEnabled = isOn } })
                Text(L("While this is on, dragging with those buttons no longer reaches other apps. You can choose exceptions later, in Settings > Mouse."))
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var permission: some View {
        if isAllowed {
            Label(L("Ready to use"), systemImage: "checkmark.circle.fill")
                .font(.system(size: 14, weight: .medium))
                .symbolRenderingMode(.palette).foregroundStyle(.white, .green)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Button(L("Open System Settings")) {
                    Accessibility.prompt()
                    Accessibility.openSettings()
                }
                .keyboardShortcut(.defaultAction)
                Text(L("Turn on {app} in the list, then come back. This page updates by itself."))
                    .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text(L("Step %d of %d", flow.step.rawValue + 1, OnboardingFlow.Step.allCases.count))
                .font(.callout).monospacedDigit().foregroundStyle(.secondary)
            Spacer()
            if flow.step != .welcome { Button(L("Back"), action: { flow.move(-1) }) }
            if flow.step == .permission, !isAllowed {
                Button(L("Later")) { flow.move(1) }
            } else {
                Button(nextTitle) { flow.isLast ? finish() : flow.move(1) }
                    .keyboardShortcut(.defaultAction)
                }
        }
        .controlSize(.large)
    }

    private var nextTitle: String {
        flow.isLast ? L("Set Up My Pad") : L("Continue")
    }
}

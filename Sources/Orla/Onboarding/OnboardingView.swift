import OrlaCore
import OrlaSystem
import SwiftUI

struct OnboardingView: View {
    let session: PadSession
    let model: SettingsModel
    let flow: OnboardingFlow
    let finish: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 32) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(title)
                        .font(.system(size: 26, weight: .semibold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(text).font(.system(size: 14)).lineSpacing(3).softText().fixedSize(horizontal: false, vertical: true)
                    extra.padding(.top, 6)
                }
                .frame(maxWidth: flow.step == .key ? .infinity : 300, alignment: .leading)
                if flow.step != .key {
                    PadFace(layout: model.configuration.base, live: session.live, detail: .names, examples: flow.step == .practice ? [] : Exemplar.tourShapes)
                        .aspectRatio(session.live.surface.ratio, contentMode: .fit)
                        .accessibilityElement()
                        .accessibilityLabel(L("Drawing of your trackpad with its sliders, buttons and shape area"))
                }
            }
            .padding(.horizontal, 36)
            .padding(.top, 28)
            .frame(maxHeight: .infinity)
            footer
        }
        .background(Ice.ground)
        .foregroundStyle(Ice.ink)
        .onAppear { session.mirrorsInWindow = true }
        .onDisappear { session.mirrorsInWindow = false }
    }

    private var isAllowed: Bool { session.status != .needsPermission }

    private var title: String {
        switch flow.step {
        case .welcome: L("Hold a key and your trackpad becomes a control pad")
        case .key: L("Which key will you hold?")
        case .permission: isAllowed ? L("Orla is allowed") : L("Let Orla see the key")
        case .practice: L("Try it now")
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
            L("macOS asks for the permission called %@. Orla uses it to notice your key and run your actions. What you type is not stored or sent.", PermissionName.current)
        case .practice:
            isAllowed
                ? L("Hold %@ and slide one finger along the edge of the trackpad. Then let go.", model.preferences.activationKeys.title)
                : L("Hold %@ and slide one finger along the edge of the trackpad. This is practice: nothing changes on your Mac until you allow %@.", model.preferences.activationKeys.title, PermissionName.current)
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
                .sheetBox()
        }
    }

    @ViewBuilder
    private var permission: some View {
        if isAllowed {
            Label(L("Ready to use"), systemImage: "checkmark.circle.fill")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Ice.line)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Button(L("Open System Settings")) {
                    Accessibility.prompt()
                    Accessibility.openSettings()
                }
                .keyboardShortcut(.defaultAction)
                .tint(Ice.control)
                Text(L("Turn on Orla in the list, then come back. This page updates by itself."))
                    .font(.system(size: 12)).softText().fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text(L("Step %d of %d", flow.step.rawValue + 1, OnboardingFlow.Step.allCases.count))
                .font(.system(size: 12)).monospacedDigit().softText()
            Spacer()
            if flow.step != .welcome { Button(L("Back"), action: { flow.move(-1) }) }
            if flow.step == .permission, !isAllowed {
                Button(L("Later")) { flow.move(1) }
            } else {
                Button(nextTitle) { flow.step == .practice ? finish() : flow.move(1) }
                    .keyboardShortcut(.defaultAction)
                    .tint(Ice.control)
            }
        }
        .padding(.horizontal, 36)
        .frame(height: 68)
        .background(Ice.panel)
        .overlay(alignment: .top) { Rectangle().fill(Ice.hairline).frame(height: 1) }
    }

    private var nextTitle: String {
        flow.step == .practice ? L("Set Up My Pad") : L("Continue")
    }
}

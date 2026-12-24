import TrackdeckCore
import SwiftUI

struct MouseEditor: View {
    let session: PadSession
    let model: SettingsModel
    @Bindable var navigation: SettingsNavigation

    private var mouse: MouseGestures { model.configuration.mouse }

    var body: some View {
        stage
            .safeAreaInset(edge: .top, spacing: 0) { StatusBanner(session: session, model: model) }
            .columnHeight()
            .background { Backdrop().continuesUnderSidebars().ignoresSafeArea() }
            .inspector(isPresented: $navigation.showsInspector) {
                panel.columnHeight().inspectorColumnWidth(min: 270, ideal: 290, max: 360).toolbar { inspectorToggle }
            }
            .navigationTitle(L("Mouse"))
            .navigationSubtitle(mouse.excludedApps.isEmpty ? L("Used in every app") : L("Used in every app, except the ones you chose"))
    }

    private var stage: some View {
        GeometryReader { proxy in
            ScrollView { content.frame(maxWidth: .infinity, minHeight: proxy.size.height) }
        }
    }

    private var content: some View {
        VStack(spacing: 18) {
            directions
                .aspectRatio(PadSurface.builtIn.ratio, contentMode: .fit)
                .frame(maxWidth: 520)
                .opacity(mouse.isEnabled ? 1 : 0.45)
            Text(L("Click a direction to change it.")).font(.callout)
            options
        }
        .padding(24)
    }

    private var directions: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                MouseFace(mouse: mouse, selection: navigation.mouseSpot)
                ForEach(MouseSpot.allCases, id: \.self) { spot in
                    MouseSpotButton(spot: spot, mouse: mouse, isSelected: navigation.mouseSpot == spot) {
                        navigation.mouseSpot = spot
                    }
                    .placed(MouseGeometry.rect(spot, in: proxy.size))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L("Mouse directions"))
    }

    private var options: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(L("Use mouse gestures"), isOn: Binding { mouse.isEnabled } set: { isOn in model.editMouse { $0.isEnabled = isOn } })
            Group {
                MouseButtonChooser(session: session, model: model)
                Toggle(
                    L("Also when I hold %@", model.preferences.activationKeys.title),
                    isOn: Binding { mouse.usesActivationKey } set: { isOn in model.editMouse { $0.usesActivationKey = isOn } }
                )
            }
            .disabled(!mouse.isEnabled)
            HStack(spacing: 10) {
                Text(L("Presets"))
                preset(L("Any mouse"), .anyMouse)
                preset("MX Master 3S", .masterPreset)
            }
            .disabled(!mouse.isEnabled)
            Divider()
            sensitivity.disabled(!mouse.isEnabled)
            MouseExceptions(model: model).disabled(!mouse.isEnabled)
        }
        .padding(16)
        .frame(maxWidth: 520, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.primary.opacity(0.1)) }
    }

    private var sensitivity: some View {
        Slider(
            value: Binding { mouse.sensitivity } set: { value in model.editMouse { $0.sensitivity = value } }, in: 0.5 ... 2, step: 0.25
        ) {
            Text(L("Drag sensitivity"))
        } minimumValueLabel: {
            Text(L("Long drag")).font(.callout).foregroundStyle(.secondary)
        } maximumValueLabel: {
            Text(L("Short drag")).font(.callout).foregroundStyle(.secondary)
        }
    }

    private func preset(_ title: String, _ preset: MouseGestures) -> some View {
        Button(title) { model.editMouse { $0 = $0.adopting(preset) } }.disabled(mouse == mouse.adopting(preset))
    }

    private var panel: some View {
        let spot = navigation.mouseSpot
        let action = mouse.action(at: spot)
        return VStack(alignment: .leading, spacing: 14) {
            PanelTitle(title: spot.title, detail: spot.detail).padding(.horizontal, 16)
            if spot == .click {
                Toggle(L("Keep the button's ordinary click"), isOn: Binding { action == nil } set: { isOn in
                    model.editMouse { $0.click = isOn ? nil : PadAction.none }
                })
                .padding(.horizontal, 16)
            }
            if let action {
                ActionPicker(action: action, session: session) { model.replaceMouseAction(action, with: $0, at: spot) }
            }
        }
        .padding(.top, 14)
        .id(spot)
    }

    @ToolbarContentBuilder
    private var inspectorToggle: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button { navigation.showsInspector.toggle() } label: {
                Label(L("Show or hide the choices"), systemImage: "sidebar.trailing")
            }
            .help(L("Show or hide the choices"))
        }
    }
}

private struct MouseSpotButton: View {
    let spot: MouseSpot
    let mouse: MouseGestures
    let isSelected: Bool
    let choose: () -> Void
    @State private var isHovered = false

    private var value: String { mouse.action(at: spot)?.title ?? L("Ordinary click") }

    var body: some View {
        Button(action: choose) {
            PieceShape(corner: 20)
                .fill(.primary.opacity(isHovered && !isSelected ? 0.07 : 0))
                .padding(5)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .help("\(spot.title): \(value)")
        .accessibilityLabel(spot.title)
        .accessibilityValue(value)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

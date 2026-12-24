import TrackdeckCore
import SwiftUI

struct TeachView: View {
    let draft: ShapeDraft
    let session: PadSession
    let model: SettingsModel

    var body: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 0)
            Text(L("Hold %@ and draw on the trackpad, or draw here with the pointer. One stroke, in the same direction each time.", model.preferences.activationKeys.title))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 520)
            DrawingSheet(draft: draft, live: session.live, surface: surface) { draft.add($0, surface: surface) }
                .aspectRatio(surface.ratio, contentMode: .fit)
                .frame(maxWidth: 760)
            SampleStrip(draft: draft, surface: surface)
            Spacer(minLength: 0)
        }
        .padding(24)
        .onAppear { session.onStrokeCaptured = { draft.add($0, surface: surface) } }
        .onDisappear { session.onStrokeCaptured = nil }
    }

    private var surface: PadSurface { session.live.surface }
}

struct TeachForm: View {
    let layout: PadLayout
    @Bindable var draft: ShapeDraft
    let session: PadSession
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Group {
                VStack(alignment: .leading, spacing: 6) {
                    title(L("Name"))
                    TextField(L("Name"), text: $draft.name, prompt: Text(L("Circle, arrow, letter M…"))).textFieldStyle(.roundedBorder)
                }
                if let other = draft.conflict(in: layout, surface: session.live.surface) {
                    Note(text: L("Very close to “%@”. {app} may mix them up. Try a different shape or direction.", other.name), kind: .warning)
                }
                title(L("Action")).padding(.bottom, -8)
            }
            .padding(.horizontal, 16)
            picker(draft.action)
            VStack(alignment: .leading, spacing: 12) {
                if let missing { Text(missing).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true) }
                HStack {
                    Button(L("Cancel"), role: .cancel) { navigation.draft = nil }.keyboardShortcut(.cancelAction)
                    Spacer()
                    Button(L("Save Shape"), action: save).keyboardShortcut(.defaultAction).disabled(missing != nil)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .padding(.top, 14)
    }

    private func title(_ text: String) -> some View { Text(text).font(.headline).accessibilityAddTraits(.isHeader) }

    private func picker(_ current: PadAction) -> some View {
        ActionPicker(action: current, session: session) { next in
            if draft.action == current { draft.action = next }
        }
    }

    private var missing: String? {
        if draft.samples.count < ShapeDraft.needed {
            let left = ShapeDraft.needed - draft.samples.count
            return left == 1 ? L("Draw it once more to save.") : L("Draw it %d more times to save.", left)
        }
        if draft.binding.name.isEmpty { return L("Give it a name to save.") }
        if draft.action == .none { return L("Choose an action to save.") }
        return nil
    }

    private func save() {
        model.commitPendingEdit()
        model.saveShape(draft.binding, in: layout.id)
        navigation.draft = nil
        navigation.zone = .canvas
    }
}

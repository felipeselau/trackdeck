import OrlaCore
import SwiftUI

struct TeachView: View {
    let layout: PadLayout
    @Bindable var draft: ShapeDraft
    let session: PadSession
    let model: SettingsModel
    let navigation: SettingsNavigation

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 20) {
                header
                Spacer(minLength: 0)
                DrawingSheet(draft: draft, live: session.live, surface: surface) { draft.add($0, surface: surface) }
                    .aspectRatio(surface.ratio, contentMode: .fit)
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                SampleStrip(draft: draft, surface: surface)
                Spacer(minLength: 0)
            }
            .belowTitleBar(24)
            Rectangle().fill(Ice.hairline).frame(width: 1)
            form.frame(width: 300).background(Ice.panel)
        }
        .onAppear {
            session.mirrorsInWindow = true
            session.onStrokeCaptured = { draft.add($0, surface: surface) }
        }
        .onDisappear {
            session.mirrorsInWindow = false
            session.onStrokeCaptured = nil
        }
    }

    private var surface: PadSurface { session.live.surface }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(draft.isNew ? L("Teach a shape") : L("Edit shape"))
                .font(.system(size: 20, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Text(L("Hold %@ and draw on the trackpad, or draw here with the pointer. One stroke, in the same direction each time.", model.preferences.activationKeys.title))
                .font(.system(size: 12)).softText().fixedSize(horizontal: false, vertical: true)
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                SectionTitle(L("Name"))
                TextField(L("Name"), text: $draft.name, prompt: Text(verbatim: ""))
                    .icePrompt(L("Circle, arrow, letter M…"), isShown: draft.name.isEmpty)
                    .iceField()
            }
            if let other = draft.conflict(in: layout, surface: surface) {
                Note(text: L("Very close to “%@”. Orla may mix them up. Try a different shape or direction.", other.name), kind: .warning)
            }
            SectionTitle(L("Action")).padding(.bottom, -8)
            picker(draft.action)
            if let missing { Text(missing).font(.system(size: 12)).softText().fixedSize(horizontal: false, vertical: true) }
            HStack {
                Button(L("Cancel"), role: .cancel) { navigation.draft = nil }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(L("Save Shape"), action: save)
                    .keyboardShortcut(.defaultAction)
                    .tint(Ice.control)
                    .disabled(missing != nil)
            }
        }
        .belowTitleBar(20)
    }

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

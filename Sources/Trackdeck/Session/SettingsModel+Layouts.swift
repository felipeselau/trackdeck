import Foundation
import TrackdeckCore

@MainActor
extension SettingsModel {
    func layout(_ id: UUID) -> PadLayout? {
        configuration.base.id == id ? configuration.base : configuration.appLayouts.first { $0.id == id }
    }

    func isBase(_ id: UUID) -> Bool { configuration.base.id == id }

    func editLayout(_ id: UUID, _ name: String, _ change: (inout PadLayout) -> Void) {
        edit(name) { $0.mutateLayout(id, change) }
    }

    func replaceSlider(_ old: SliderFunction?, with new: SliderFunction?, on edge: PadEdge, in id: UUID) {
        guard let layout = layout(id), layout.slider(on: edge) == old else { return }
        setSlider(new, on: edge, in: id)
    }

    func setSlider(_ function: SliderFunction?, on edge: PadEdge, in id: UUID) {
        editLayout(id, L("Change slider")) { $0.setSlider(function, on: edge) }
    }

    func addButton(in id: UUID) -> Int? {
        guard let count = layout(id)?.buttons.count, count < PadLayout.maximumButtons else { return nil }
        editLayout(id, L("Add button")) { $0.buttons.append(PadButton(action: .none)) }
        return count
    }

    func removeButton(_ index: Int, in id: UUID) {
        editLayout(id, L("Remove button")) {
            guard $0.buttons.indices.contains(index) else { return }
            $0.buttons.remove(at: index)
        }
    }

    func moveButton(_ index: Int, to target: Int, in id: UUID) {
        editLayout(id, L("Move button")) {
            guard $0.buttons.indices.contains(index), $0.buttons.indices.contains(target) else { return }
            $0.buttons.insert($0.buttons.remove(at: index), at: target)
        }
    }

    func replaceAction(_ old: PadAction, with new: PadAction, ofButton buttonID: UUID, in id: UUID) {
        guard let index = layout(id)?.buttons.firstIndex(where: { $0.id == buttonID && $0.action == old }) else { return }
        setButtonAction(new, at: index, in: id)
    }

    func setButtonAction(_ action: PadAction, at index: Int, in id: UUID) {
        editLayout(id, L("Change button")) {
            guard $0.buttons.indices.contains(index) else { return }
            $0.buttons[index].action = action
        }
    }

    func setButtonWeight(_ weight: Double, at index: Int, in id: UUID) {
        editLayout(id, L("Change button width")) {
            guard $0.buttons.indices.contains(index) else { return }
            $0.buttons[index].weight = weight
        }
    }

    func saveShape(_ shape: ShapeBinding, in id: UUID) {
        editLayout(id, L("Save shape")) { layout in
            if let index = layout.shapes.firstIndex(where: { $0.id == shape.id }) {
                layout.shapes[index] = shape
            } else {
                layout.shapes.append(shape)
            }
        }
    }

    func deleteShape(_ shape: ShapeBinding, in id: UUID) {
        remove(L("Shape “%@” deleted", shape.name)) {
            $0.mutateLayout(id) { layout in layout.shapes.removeAll { $0.id == shape.id } }
        }
    }

    func deleteLayout(_ id: UUID) {
        guard let layout = layout(id), !isBase(id) else { return }
        remove(L("Layout “%@” deleted", layout.displayName)) { $0.appLayouts.removeAll { $0.id == id } }
    }

    func rename(_ id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        editLayout(id, L("Rename layout")) { $0.name = trimmed }
    }

    func place(_ layout: PadLayout, for bundleID: String?) -> UUID {
        guard let bundleID else {
            let id = configuration.base.id
            edit(L("Replace layout")) { configuration in
                var next = layout.copied(id: id, bundleID: nil)
                next.name = configuration.base.name
                configuration.base = next
            }
            return id
        }
        let existing = configuration.appLayouts.first { $0.bundleID == bundleID }
        let next = layout.copied(id: existing?.id ?? UUID(), bundleID: bundleID)
        edit(existing == nil ? L("Add layout") : L("Replace layout")) { configuration in
            if let index = configuration.appLayouts.firstIndex(where: { $0.bundleID == bundleID }) {
                configuration.appLayouts[index] = next
            } else {
                configuration.appLayouts.append(next)
            }
        }
        return next.id
    }
}

extension Configuration {
    mutating func mutateLayout(_ id: UUID, _ change: (inout PadLayout) -> Void) {
        if base.id == id {
            change(&base)
        } else if let index = appLayouts.firstIndex(where: { $0.id == id }) {
            change(&appLayouts[index])
        }
    }
}

extension PadLayout {
    mutating func setSlider(_ function: SliderFunction?, on edge: PadEdge) {
        switch edge {
        case .left: left = function
        case .right: right = function
        case .bottom: bottom = function
        }
    }

    func copied(id: UUID, bundleID: String?) -> PadLayout {
        var copy = self
        copy.id = id
        copy.bundleID = bundleID
        copy.buttons = buttons.map { PadButton(action: $0.action, weight: $0.weight) }
        copy.shapes = shapes.map { ShapeBinding(name: $0.name, samples: $0.samples, action: $0.action) }
        return copy
    }
}

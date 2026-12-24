import Foundation
import Observation
import TrackdeckCore

@MainActor
@Observable
final class ShapeDraft {
    static let needed = 3
    static let limit = 8

    let id: UUID
    let isNew: Bool
    var name: String
    var action: PadAction
    var samples: [Stroke]
    var problem: String?

    init(_ shape: ShapeBinding? = nil) {
        id = shape?.id ?? UUID()
        isNew = shape == nil
        name = shape?.name ?? ""
        action = shape?.action ?? .none
        samples = shape?.samples ?? []
    }

    var binding: ShapeBinding {
        ShapeBinding(id: id, name: name.trimmingCharacters(in: .whitespacesAndNewlines), samples: samples, action: action)
    }

    func add(_ stroke: Stroke, surface: PadSurface) {
        guard samples.count < Self.limit else {
            problem = L("Eight samples are enough. Remove one to draw another.")
            return
        }
        guard StrokeRecognizer.isUsable(stroke, surface: surface) else {
            problem = L("That was too small to read. Draw it larger, in one stroke.")
            return
        }
        problem = nil
        samples.append(stroke)
    }

    func remove(at index: Int) {
        guard samples.indices.contains(index) else { return }
        samples.remove(at: index)
        problem = nil
    }

    func conflict(in layout: PadLayout, surface: PadSurface) -> ShapeBinding? {
        guard !samples.isEmpty else { return nil }
        return StrokeRecognizer.conflict(for: samples, among: layout.shapes.filter { $0.id != id }, surface: surface)
    }
}

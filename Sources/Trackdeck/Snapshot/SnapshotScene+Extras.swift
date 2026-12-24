import TrackdeckCore
import SwiftUI

extension SnapshotScene {
    static func sheets() -> [SnapshotScene] {
        let apps = ["com.apple.Safari", "com.apple.mail", "com.apple.Notes", "com.apple.iCal", "com.apple.Preview"].compactMap { id in
            AppInfo.name(for: id).map { AppInfo(bundleID: id, name: $0) }
        }
        return [
            SnapshotScene(name: "sheet-add-layout", size: NSSize(width: 520, height: 480), prepare: { _ in }) { stage in
                AnyView(AddLayoutView(source: nil, model: stage.model, navigation: stage.navigation, apps: apps))
            },
            SnapshotScene(name: "sheet-import", size: NSSize(width: 580, height: 400), prepare: { _ in }) { stage in
                var layout = stage.base
                layout.name = "Studio"
                layout.buttons = [
                    PadButton(action: .typeText(L("Thanks, I will reply today."))),
                    PadButton(action: .openLink("https://example.com/board")),
                    PadButton(action: .runShortcut(name: "Resize images")),
                ]
                return AnyView(ImportReview(layout: layout, model: stage.model, navigation: stage.navigation))
            },
        ]
    }

    static func indicators() -> [SnapshotScene] {
        let states: [(String, (SnapshotStage) -> Void)] = [
            ("idle", { $0.play([]) }),
            ("slider", { $0.slide(.left) }),
            ("slider-steps", { stage in
                stage.model.setSlider(.switchTabs, on: .bottom, in: stage.base.id)
                stage.slide(.bottom)
            }),
            ("button", { $0.rest(on: 1) }),
            ("fired", { $0.rest(on: 1, lifts: true) }),
            ("stroke", { stage in
                let points = stage.base.shapes.first?.samples.first?.points ?? []
                stage.play(Array(points.prefix(points.count * 3 / 4)))
            }),
            ("matched", { $0.play($0.base.shapes.first?.samples.first?.points ?? [], lifts: true) }),
            ("no-match", { $0.play(zigzag, lifts: true) }),
        ]
        let grounds: [String: [SnapshotGround]] = ["slider": SnapshotGround.allCases, "idle": SnapshotGround.allCases, "stroke": [.plain, .page, .photo]]
        return [IndicatorStyle.fullPad, .minimal].flatMap { style in
            states.flatMap { state in (grounds[state.0] ?? [.plain]).map { ground in
                SnapshotScene(
                    name: "pad-\(style == .minimal ? "line" : "full")-\(state.0)-\(ground.rawValue)",
                    size: IndicatorView.size(for: style, surface: .builtIn),
                    ground: ground, showsInContrast: state.0 == "slider" || state.0 == "matched", prepare: state.1
                ) { AnyView(IndicatorView(live: $0.session.live, style: style)) }
            } }
        }
    }

    private static var zigzag: [PadPoint] {
        let corners = [(0.25, 0.3), (0.4, 0.6), (0.45, 0.3), (0.6, 0.65), (0.62, 0.35), (0.75, 0.55)].map { PadPoint(x: $0.0, y: $0.1) }
        return zip(corners, corners.dropFirst()).flatMap { DemoScript.line(from: $0, to: $1, count: 12) }
    }
}

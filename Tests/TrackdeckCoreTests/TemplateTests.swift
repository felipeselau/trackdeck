import Foundation
import Testing
@testable import TrackdeckCore

@Suite struct TemplateTests {
    @Test func thereIsAUsefulSetOfBothKinds() {
        #expect((18...26).contains(PadTemplate.all.count))
        #expect(PadTemplate.all.filter { $0.kind == .general }.count >= 5)
        #expect(Set(PadTemplate.all.map(\.id)).count == PadTemplate.all.count)
        #expect(Set(PadTemplate.all.map(\.name)).count == PadTemplate.all.count)
    }

    @Test(arguments: [
        "com.apple.Safari", "com.google.Chrome", "com.apple.finder", "com.apple.Notes", "com.apple.mail",
        "com.apple.Music", "com.spotify.client", "com.microsoft.VSCode", "com.apple.Terminal",
        "com.figma.Desktop", "com.apple.dt.Xcode", "com.tinyspeck.slackmacgap", "com.apple.Keynote",
    ])
    func popularAppsHaveOneTemplate(_ bundleID: String) {
        #expect(PadTemplate.all.filter { $0.bundleIDs.contains(bundleID) }.count == 1)
    }

    @Test func kindsAndBundlesAgree() {
        for template in PadTemplate.all {
            #expect(template.bundleIDs.isEmpty == (template.kind == .general), "\(template.id)")
        }
    }

    @Test func everyTemplateIsAValidLayoutThatDoesSomething() throws {
        for template in PadTemplate.all {
            let layout = template.layout
            #expect((1...PadLayout.maximumButtons).contains(layout.buttons.count), "\(template.id)")
            #expect(!layout.buttons.contains { $0.action == .none })
            #expect(layout.left != nil || layout.right != nil || layout.bottom != nil)
            _ = try ConfigurationStore.importLayout(ConfigurationStore.exportLayout(layout))
        }
    }

    @Test func instantiatingGivesFreshIdentity() throws {
        let template = try #require(PadTemplate.all.first { $0.kind == .app })
        let first = template.instantiate(bundleID: "com.example.app")
        let second = template.instantiate(bundleID: nil)
        #expect(first.bundleID == "com.example.app")
        #expect(second.bundleID == nil)
        #expect(first.id != second.id)
        #expect(Set(first.buttons.map(\.id)).isDisjoint(with: second.buttons.map(\.id)))
        #expect(first.buttons.map(\.action) == template.layout.buttons.map(\.action))
        #expect(first.name == template.name)
    }

    @Test func theStarterIsTheEverydayPad() {
        let base = Configuration.starter.base
        #expect(base.left == .brightness)
        #expect(base.right == .volume)
        #expect(base.bottom == nil)
        #expect(base.buttons.map(\.action) == [.system(.previousTrack), .system(.playPause), .system(.nextTrack)])
        #expect(base.isCanvasEnabled)
        #expect(base.shapes.isEmpty)
        #expect(base.bundleID == nil)
        #expect(Configuration.starter.appLayouts.isEmpty)
    }
}

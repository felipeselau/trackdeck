import Foundation
import TrackdeckCore
import Testing
@testable import Trackdeck

struct IdentityTests {
    private static let resources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources")

    private func strings(_ language: String) throws -> [String: String] {
        let file = Self.resources.appendingPathComponent("\(language).lproj/Localizable.strings")
        let list = try PropertyListSerialization.propertyList(from: Data(contentsOf: file), format: nil)
        return try #require(list as? [String: String])
    }

    @Test func bothLanguagesHoldTheSameKeys() throws {
        #expect(try Set(strings("en").keys) == Set(strings("pt-BR").keys))
    }

    @Test(arguments: ["en", "pt-BR"]) func noStringSpellsTheName(language: String) throws {
        for (key, value) in try strings(language) {
            #expect(!key.contains("Trackdeck") && !value.contains("Trackdeck"), "\(key)")
            #expect(key.contains("{app}") == value.contains("{app}"), "\(key)")
        }
    }

    @Test func portugueseTreatsTheNameAsMasculine() throws {
        let feminine = #/(?i)\b(a|da|na|à|pela|uma) \{app\}/#
        for (key, value) in try strings("pt-BR") {
            #expect(value.firstMatch(of: feminine) == nil, "\(key)")
        }
    }

    @Test func placeholdersMatchAcrossLanguages() throws {
        let english = try strings("en")
        let portuguese = try strings("pt-BR")
        for (key, value) in english {
            let expected = value.matches(of: #/%[@d]/#).count
            #expect(portuguese[key]?.matches(of: #/%[@d]/#).count == expected, "\(key)")
        }
    }

    @Test func everyStringInTheCodeIsTranslated() throws {
        let known = try Set(strings("en").keys)
        let sources = Self.resources.deletingLastPathComponent().appendingPathComponent("Sources/Trackdeck")
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        for case let file as URL in files where file.pathExtension == "swift" {
            let text = try String(contentsOf: file, encoding: .utf8)
            for match in text.matches(of: #/\bL\("((?:[^"\\]|\\.)*)"/#) {
                #expect(known.contains(String(match.1)), "\(file.lastPathComponent): \(match.1)")
            }
        }
    }
}

struct PadGeometryTests {
    @Test(arguments: [CGSize.zero, CGSize(width: 4, height: 2), CGSize(width: 59, height: 200)])
    func aSqueezedPadDrawsNothing(size: CGSize) { #expect(!PadGeometry(size: size).isDrawable) }

    @Test func aPieceWithoutRoomHasNoOutline() {
        #expect(PieceShape(corner: 20).path(in: .zero).isEmpty)
        #expect(PieceShape().path(in: CGRect(x: 0, y: 0, width: 2, height: 2).insetBy(dx: 3, dy: 3)).isEmpty)
    }

    @Test func piecesNeverTouchAndStayInsideThePad() {
        let size = CGSize(width: 324, height: 200)
        let geometry = PadGeometry(size: size)
        let pieces = geometry.regions(of: Configuration.starter.base, showsOffZones: true).map { geometry.piece($0.rect) }
        #expect(pieces.count > 4)
        for (index, piece) in pieces.enumerated() {
            #expect(CGRect(origin: .zero, size: size).contains(piece))
            for other in pieces.dropFirst(index + 1) { #expect(!piece.intersects(other)) }
        }
    }
}

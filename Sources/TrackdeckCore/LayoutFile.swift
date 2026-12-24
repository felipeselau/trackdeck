import Foundation

public enum LayoutImportError: Error, Equatable, Sendable {
    case tooLarge
    case notALayout
    case newerVersion
    case invalidContent
}

enum LayoutFile {
    private static let format = "trackdeck-layout"
    private static let readableFormats: Set<String> = [format, "orla-layout"]
    private static let version = 1
    private static let maximumBytes = 5_000_000

    private struct Header: Codable {
        var format: String
        var version: Int
    }

    private struct Body: Codable {
        var format: String
        var version: Int
        var layout: PadLayout
    }

    static func encode(_ layout: PadLayout) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(Body(format: format, version: version, layout: layout))
    }

    static func decode(_ data: Data) throws -> PadLayout {
        guard data.count <= maximumBytes else { throw LayoutImportError.tooLarge }
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(Header.self, from: data), readableFormats.contains(header.format) else {
            throw LayoutImportError.notALayout
        }
        guard header.version <= version else { throw LayoutImportError.newerVersion }
        guard header.version > 0, let body = try? decoder.decode(Body.self, from: data) else {
            throw LayoutImportError.invalidContent
        }
        return try UntrustedLayout.checked(body.layout).withFreshIdentity()
    }
}

private enum UntrustedLayout {
    private static let maximumName = 200
    private static let maximumText = 20_000
    private static let maximumPath = 4_096
    private static let maximumShapes = 100
    private static let maximumSamples = 20
    private static let maximumPoints = 5_000
    private static let weights = 0.01...100.0
    private static let coordinates = -1.0...2.0
    private static let refusedSchemes: Set<String> = ["file", "javascript", "data", "vbscript"]
    private static let allModifiers = 31

    static func checked(_ layout: PadLayout) throws -> PadLayout {
        try require(layout.buttons.count <= PadLayout.maximumButtons && layout.shapes.count <= maximumShapes)
        var result = layout
        result.name = try name(layout.name)
        if let bundleID = layout.bundleID {
            try require((1...255).contains(bundleID.utf8.count) && bundleID.utf8.allSatisfy(isBundleCharacter))
        }
        result.left = try layout.left.map(slider)
        result.right = try layout.right.map(slider)
        result.bottom = try layout.bottom.map(slider)
        result.buttons = try layout.buttons.map { button in
            try require(weights.contains(button.weight))
            return PadButton(id: button.id, action: try action(button.action), weight: button.weight)
        }
        result.shapes = try layout.shapes.map(shape)
        return result
    }

    private static func shape(_ shape: ShapeBinding) throws -> ShapeBinding {
        try require(shape.samples.count <= maximumSamples)
        for sample in shape.samples {
            try require(sample.points.count <= maximumPoints)
            try require(sample.points.allSatisfy { coordinates.contains($0.x) && coordinates.contains($0.y) })
        }
        return ShapeBinding(
            id: shape.id, name: try name(shape.name), samples: shape.samples, action: try action(shape.action)
        )
    }

    private static func slider(_ function: SliderFunction) throws -> SliderFunction {
        guard case .custom(let up, let down) = function else { return function }
        return .custom(up: try action(up), down: try action(down))
    }

    private static func action(_ action: PadAction) throws -> PadAction {
        switch action {
        case .none, .system:
            return action
        case .keystroke(let combo):
            try require(combo.keyCode < 128 && (0...allModifiers).contains(combo.modifiers.rawValue))
            let isUnrecorded = combo.label.isEmpty && combo.keyCode == 0 && combo.modifiers.isEmpty
            let label = isUnrecorded ? "" : KeyName.label(for: combo.keyCode) ?? "Key \(combo.keyCode)"
            return .keystroke(KeyCombo(keyCode: combo.keyCode, modifiers: combo.modifiers, label: label))
        case .typeText(let text):
            try require(text.count <= maximumText)
            return .typeText(visible(text, keeping: ["\n", "\t"]))
        case .openFile(let path):
            try require(path.utf8.count <= maximumPath && visible(path) == path)
            return action
        case .openLink(let link):
            try require(link.utf8.count <= maximumPath && visible(link) == link && !refersToThisMac(link))
            return action
        case .runShortcut(let shortcut):
            return .runShortcut(name: try name(shortcut))
        }
    }

    private static func refersToThisMac(_ link: String) -> Bool {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let colon = trimmed.firstIndex(of: ":") else { return false }
        return refusedSchemes.contains(trimmed[..<colon].lowercased())
    }

    private static func name(_ text: String) throws -> String {
        try require(text.count <= maximumName)
        return visible(text)
    }

    private static func visible(_ text: String, keeping kept: Set<Unicode.Scalar> = []) -> String {
        let joiner: Unicode.Scalar = "\u{200D}"
        var result = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar.properties.generalCategory {
            case .control, .format, .lineSeparator, .paragraphSeparator, .surrogate, .unassigned:
                if scalar == joiner || kept.contains(scalar) { result.append(scalar) }
            default:
                result.append(scalar)
            }
        }
        return String(result)
    }

    private static func isBundleCharacter(_ byte: UInt8) -> Bool {
        switch byte {
        case UInt8(ascii: "a")...UInt8(ascii: "z"), UInt8(ascii: "A")...UInt8(ascii: "Z"),
             UInt8(ascii: "0")...UInt8(ascii: "9"), UInt8(ascii: "."), UInt8(ascii: "-"), UInt8(ascii: "_"):
            true
        default:
            false
        }
    }

    private static func require(_ condition: Bool) throws {
        guard condition else { throw LayoutImportError.invalidContent }
    }
}

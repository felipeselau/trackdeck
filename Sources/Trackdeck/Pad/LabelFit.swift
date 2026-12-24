import AppKit
import TrackdeckCore

@MainActor
enum LabelFit {
    static let margin: CGFloat = 8
    static let spacing: CGFloat = 4
    private static let gap: CGFloat = 12
    private static let symbolHeight: CGFloat = 20

    static func rowSize(for layout: PadLayout, at index: Int, in area: CGSize) -> CGFloat? {
        let frames = ZoneMap(layout: layout).buttonFrames()
        guard frames.indices.contains(index), frames.count == layout.buttons.count, frames[index].width > 0 else {
            return size(for: L("Add a button"), in: area)
        }
        let scale = area.width / frames[index].width
        let sizes = zip(layout.buttons, frames).map { button, frame in
            size(for: button.action.title, in: CGSize(width: frame.width * scale, height: area.height))
        }
        return sizes.contains(nil) ? nil : sizes.compactMap { $0 }.min()
    }

    static func size(for text: String, in area: CGSize) -> CGFloat? {
        let width = area.width - margin * 2 - gap
        return [12, 11].first { size in
            let font = NSFont.systemFont(ofSize: size, weight: .medium)
            func measure(_ text: String, _ limit: CGFloat) -> CGSize {
                (text as NSString).boundingRect(
                    with: CGSize(width: limit, height: .greatestFiniteMagnitude),
                    options: .usesLineFragmentOrigin, attributes: [.font: font]
                ).size
            }
            let line = measure("X", .greatestFiniteMagnitude).height
            let widestWord = text.split(separator: " ").map { measure(String($0), .greatestFiniteMagnitude).width }.max() ?? 0
            let height = measure(text, width).height
            return widestWord <= width && height < line * 2.5
                && symbolHeight + spacing + height <= area.height - gap - 6
        }
    }
}

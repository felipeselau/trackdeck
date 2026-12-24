import AppKit

@MainActor
enum LabelFit {
    static let margin: CGFloat = 4
    static let spacing: CGFloat = 4
    private static let symbolHeight: CGFloat = 20

    static func size(for text: String, in area: CGSize) -> CGFloat? {
        let width = area.width - margin * 2 - 1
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
                && symbolHeight + spacing + height <= area.height - 6
        }
    }
}

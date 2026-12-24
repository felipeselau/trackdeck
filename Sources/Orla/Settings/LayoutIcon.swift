import SwiftUI

struct LayoutIcon: View {
    let bundleID: String?
    var size: CGFloat = 20

    var body: some View {
        Group {
            if let image = AppInfo.icon(for: bundleID) {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                Image(systemName: bundleID == nil ? "square.grid.2x2" : "app.dashed")
                    .font(.system(size: size * 0.72, weight: .medium))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

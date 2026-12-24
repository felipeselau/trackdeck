import SwiftUI

enum SnapshotGround: String, CaseIterable {
    case plain, page, night, photo
}

struct SnapshotGroundView: View {
    let ground: SnapshotGround

    var body: some View {
        switch ground {
        case .plain: Backdrop()
        case .page:
            ZStack(alignment: .topLeading) {
                Color.white
                lines.foregroundStyle(.black)
            }
        case .night:
            ZStack(alignment: .topLeading) {
                Color(hex: 0x101114)
                lines.foregroundStyle(Color(hex: 0xC8CCD2))
            }
        case .photo:
            ZStack {
                LinearGradient(
                    colors: [0xF7C873, 0xE2603B, 0x3A6EA5, 0x123247].map { Color(hex: $0) },
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                ForEach(0 ..< 26, id: \.self) { index in
                    let part = Double(index)
                    Ellipse()
                        .fill(Color(hex: [0xFFF3D0, 0x0B1D2B, 0x5FB37A, 0xD9442F][index % 4]).opacity(0.75))
                        .frame(width: 34 + part.truncatingRemainder(dividingBy: 5) * 22, height: 26 + part.truncatingRemainder(dividingBy: 3) * 24)
                        .offset(x: (part * 73).truncatingRemainder(dividingBy: 380) - 190, y: (part * 47).truncatingRemainder(dividingBy: 260) - 130)
                }
            }
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(0 ..< 14, id: \.self) { index in
                Text(verbatim: String(repeating: index % 3 == 0 ? "Meeting notes and next steps. " : "The report is due on Friday at noon. ", count: 3))
                    .font(.system(size: 13)).lineLimit(1).fixedSize()
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .clipped()
    }
}

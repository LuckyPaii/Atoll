import SwiftUI
import OpenIslandCore

struct WorkLabelBadge: View {
    let label: WorkLabel
    var body: some View {
        HStack(spacing: 3) {
            Text(label.emoji).font(.system(size: 9))
            Text(label.name).font(.system(size: 10, weight: .semibold))
        }
        .padding(.horizontal, 6).padding(.vertical, 2)
        .background((Color(hex: label.colorHex) ?? .gray).opacity(0.22))
        .foregroundStyle(Color(hex: label.colorHex) ?? .gray)
        .clipShape(Capsule())
    }
}

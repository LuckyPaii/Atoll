import SwiftUI
import OpenIslandCore

struct WorkLabelPickerView: View {
    let catalog: WorkLabelCatalog
    let currentID: String?
    var lang: LanguageManager = .shared
    let onPick: (_ labelID: String?, _ remember: Bool) -> Void
    @State private var remember = true

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(lang.t("workLabel.picker.title"))
                .font(.caption2).foregroundStyle(.secondary)
                .padding(.bottom, 2)
            ForEach(catalog.labels) { label in
                Button {
                    onPick(label.id, remember)
                } label: {
                    HStack(spacing: 8) {
                        Circle().fill(Color(hex: label.colorHex) ?? .gray)
                            .frame(width: 9, height: 9)
                        Text("\(label.emoji) \(label.name)").font(.system(size: 12))
                        Spacer()
                        if label.id == currentID {
                            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Divider().padding(.vertical, 2)
            Toggle(lang.t("workLabel.picker.remember"), isOn: $remember)
                .font(.system(size: 11))
                .toggleStyle(.checkbox)
        }
        .padding(10)
        .frame(width: 220)
    }
}

import SwiftUI
import OpenIslandCore

// MARK: - Work Label Settings Pane

struct WorkLabelSettingsPane: View {
    var model: AppModel

    var body: some View {
        WorkLabelSettingsContent(model: model)
            .navigationTitle("工作标签 / Work Labels")
    }
}

// MARK: - Content (holds local working state)

private struct WorkLabelSettingsContent: View {
    var model: AppModel

    var body: some View {
        Form {
            Section {
                ForEach(model.workLabelCatalog.labels) { label in
                    WorkLabelRow(label: label, onUpdate: { updated in
                        var catalog = model.workLabelCatalog
                        if let idx = catalog.labels.firstIndex(where: { $0.id == label.id }) {
                            catalog.labels[idx] = updated
                            model.updateWorkLabelCatalog(catalog)
                        }
                    }, onDelete: {
                        var catalog = model.workLabelCatalog
                        catalog.labels.removeAll { $0.id == label.id }
                        model.updateWorkLabelCatalog(catalog)
                    })
                }
            } header: {
                Text("标签列表")
            } footer: {
                Text("内置标签（灰色锁图标）不可删除，但可修改名称、颜色和 Emoji。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button {
                    var catalog = model.workLabelCatalog
                    let newLabel = WorkLabel(
                        id: "custom.\(UUID().uuidString)",
                        name: "新标签",
                        emoji: "🏷️",
                        colorHex: "#9AA0AC",
                        isBuiltIn: false,
                        keywords: []
                    )
                    catalog.labels.append(newLabel)
                    model.updateWorkLabelCatalog(catalog)
                } label: {
                    Label("新建标签", systemImage: "plus.circle.fill")
                }
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Individual label row

private struct WorkLabelRow: View {
    let label: WorkLabel
    let onUpdate: (WorkLabel) -> Void
    let onDelete: () -> Void

    @State private var name: String
    @State private var emoji: String
    @State private var colorHex: String
    @State private var keywordsText: String
    @State private var showingDeleteConfirm = false

    init(label: WorkLabel, onUpdate: @escaping (WorkLabel) -> Void, onDelete: @escaping () -> Void) {
        self.label = label
        self.onUpdate = onUpdate
        self.onDelete = onDelete
        _name = State(initialValue: label.name)
        _emoji = State(initialValue: label.emoji)
        _colorHex = State(initialValue: label.colorHex)
        _keywordsText = State(initialValue: label.keywords.joined(separator: ", "))
    }

    private var displayColor: Color {
        Color(hex: colorHex) ?? .gray
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Row 1: emoji + name + color swatch + optional delete
            HStack(spacing: 10) {
                // Emoji field
                TextField("Emoji", text: $emoji)
                    .frame(width: 38)
                    .multilineTextAlignment(.center)
                    .onSubmit { pushUpdate() }
                    .onChange(of: emoji) { _, _ in pushUpdate() }

                // Name field
                TextField("名称", text: $name)
                    .onSubmit { pushUpdate() }
                    .onChange(of: name) { _, _ in pushUpdate() }

                Spacer()

                // Color: hex TextField + color swatch
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(displayColor)
                        .frame(width: 20, height: 20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                        )

                    TextField("#hex", text: $colorHex)
                        .frame(width: 72)
                        .font(.system(size: 11.5, design: .monospaced))
                        .onSubmit { pushUpdate() }
                        .onChange(of: colorHex) { _, _ in pushUpdate() }
                }

                // Delete button (custom labels only)
                if !label.isBuiltIn {
                    Button(role: .destructive) {
                        showingDeleteConfirm = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                    .confirmationDialog(
                        "删除标签「\(label.name)」？",
                        isPresented: $showingDeleteConfirm,
                        titleVisibility: .visible
                    ) {
                        Button("删除", role: .destructive) { onDelete() }
                        Button("取消", role: .cancel) {}
                    }
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .frame(width: 20)
                }
            }

            // Row 2: keywords (custom labels only)
            if !label.isBuiltIn {
                HStack(spacing: 6) {
                    Text("关键词")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 42, alignment: .leading)
                    TextField("用英文逗号分隔，如 bug, fix, error", text: $keywordsText)
                        .font(.system(size: 11.5))
                        .onSubmit { pushUpdate() }
                        .onChange(of: keywordsText) { _, _ in pushUpdate() }
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func pushUpdate() {
        let keywords = keywordsText
            .split(separator: ",", omittingEmptySubsequences: true)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var updated = label
        updated.name = name.isEmpty ? label.name : name
        updated.emoji = emoji.isEmpty ? label.emoji : emoji
        updated.colorHex = colorHex
        updated.keywords = keywords
        onUpdate(updated)
    }
}

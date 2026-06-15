import SwiftUI
import OpenIslandCore

// MARK: - Work Label Settings Pane

struct WorkLabelSettingsPane: View {
    var model: AppModel

    private var lang: LanguageManager { model.lang }

    var body: some View {
        WorkLabelSettingsContent(model: model)
            .navigationTitle(lang.t("settings.workLabels.title"))
    }
}

// MARK: - Content (holds local working state)

private struct WorkLabelSettingsContent: View {
    var model: AppModel

    private var lang: LanguageManager { model.lang }

    var body: some View {
        Form {
            Section {
                ForEach(model.workLabelCatalog.labels) { label in
                    WorkLabelRow(label: label, lang: lang, onUpdate: { updated in
                        var catalog = model.workLabelCatalog
                        if let idx = catalog.labels.firstIndex(where: { $0.id == label.id }) {
                            catalog.labels[idx] = updated
                            model.updateWorkLabelCatalog(catalog)
                        }
                    }, onDelete: {
                        guard !label.isBuiltIn else { return }
                        var catalog = model.workLabelCatalog
                        catalog.labels.removeAll { $0.id == label.id }
                        model.updateWorkLabelCatalog(catalog)
                    })
                }
            } header: {
                Text(lang.t("settings.workLabels.sectionHeader"))
            } footer: {
                Text(lang.t("settings.workLabels.sectionFooter"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button {
                    var catalog = model.workLabelCatalog
                    let newLabel = WorkLabel(
                        id: "custom.\(UUID().uuidString)",
                        name: lang.t("settings.workLabels.fieldName"),
                        emoji: "🏷️",
                        colorHex: "#9AA0AC",
                        isBuiltIn: false,
                        keywords: []
                    )
                    catalog.labels.append(newLabel)
                    model.updateWorkLabelCatalog(catalog)
                } label: {
                    Label(lang.t("settings.workLabels.add"), systemImage: "plus.circle.fill")
                }
            }

            Section {
                Toggle(lang.t("settings.workLabels.llm.toggle"), isOn: Binding(
                    get: { model.llmLabelingEnabled },
                    set: { model.llmLabelingEnabled = $0 }
                ))

                if model.llmLabelingEnabled {
                    LabeledContent(lang.t("settings.workLabels.llm.endpoint")) {
                        TextField(
                            lang.t("settings.workLabels.llm.endpointPlaceholder"),
                            text: Binding(
                                get: { model.llmEndpointString },
                                set: { model.llmEndpointString = $0 }
                            )
                        )
                        .autocorrectionDisabled()
                        .font(.system(size: 11.5, design: .monospaced))
                    }

                    LabeledContent(lang.t("settings.workLabels.llm.model")) {
                        TextField(
                            lang.t("settings.workLabels.llm.modelPlaceholder"),
                            text: Binding(
                                get: { model.llmModel },
                                set: { model.llmModel = $0 }
                            )
                        )
                        .autocorrectionDisabled()
                        .font(.system(size: 11.5, design: .monospaced))
                    }

                    LabeledContent(lang.t("settings.workLabels.llm.apiKey")) {
                        SecureField(
                            lang.t("settings.workLabels.llm.apiKeyPlaceholder"),
                            text: Binding(
                                get: { model.llmApiKey },
                                set: { model.llmApiKey = $0 }
                            )
                        )
                        .font(.system(size: 11.5, design: .monospaced))
                    }
                }
            } header: {
                Text(lang.t("settings.workLabels.llm.sectionHeader"))
            } footer: {
                Text(lang.t("settings.workLabels.llm.sectionFooter"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Individual label row

private struct WorkLabelRow: View {
    let label: WorkLabel
    let lang: LanguageManager
    let onUpdate: (WorkLabel) -> Void
    let onDelete: () -> Void

    @State private var name: String
    @State private var emoji: String
    @State private var colorHex: String
    @State private var keywordsText: String
    @State private var showingDeleteConfirm = false

    init(label: WorkLabel, lang: LanguageManager, onUpdate: @escaping (WorkLabel) -> Void, onDelete: @escaping () -> Void) {
        self.label = label
        self.lang = lang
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
                TextField(lang.t("settings.workLabels.fieldName"), text: $name)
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
                        String(format: lang.t("settings.workLabels.delete.confirm"), label.name),
                        isPresented: $showingDeleteConfirm,
                        titleVisibility: .visible
                    ) {
                        Button(lang.t("settings.workLabels.delete.action"), role: .destructive) { onDelete() }
                        Button(lang.t("settings.workLabels.cancel"), role: .cancel) {}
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
                    Text(lang.t("settings.workLabels.fieldKeywords"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(width: 42, alignment: .leading)
                    TextField(lang.t("settings.workLabels.fieldKeywordsPlaceholder"), text: $keywordsText)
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

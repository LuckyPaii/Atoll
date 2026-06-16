import Foundation

public struct SessionClassification: Equatable, Sendable {
    public var projectKey: String
    public var projectDisplayName: String
    public var labelID: String?
    public var source: LabelSource
    public init(projectKey: String, projectDisplayName: String,
                labelID: String?, source: LabelSource) {
        self.projectKey = projectKey; self.projectDisplayName = projectDisplayName
        self.labelID = labelID; self.source = source
    }
}

public struct SessionClassifier: Sendable {
    public let suggester: LabelSuggester
    public init(suggester: LabelSuggester = HeuristicLabelSuggester()) {
        self.suggester = suggester
    }

    public func classify(signals: SessionSignals, projectKey: String, projectDisplayName: String,
                         manualLabelID: String?, catalog: WorkLabelCatalog,
                         memory: ProjectLabelMemory) -> SessionClassification {
        let displayName = memory.aliasByProjectKey[projectKey] ?? projectDisplayName

        func valid(_ id: String?) -> String? {
            guard let id, catalog.label(id: id) != nil else { return nil }
            return id
        }

        if let manual = valid(manualLabelID) {
            return .init(projectKey: projectKey, projectDisplayName: displayName,
                         labelID: manual, source: .manual)
        }
        if let sticky = valid(memory.labelByProjectKey[projectKey]) {
            return .init(projectKey: projectKey, projectDisplayName: displayName,
                         labelID: sticky, source: .sticky)
        }
        if let suggested = valid(suggester.suggestLabelID(for: signals, in: catalog)) {
            return .init(projectKey: projectKey, projectDisplayName: displayName,
                         labelID: suggested, source: suggester.sourceTag)
        }
        return .init(projectKey: projectKey, projectDisplayName: displayName,
                     labelID: nil, source: .unclassified)
    }
}

import Foundation

public struct SessionSignals: Equatable, Sendable {
    public var workingDirectory: String?
    public var folderName: String?
    public var initialPrompt: String?
    public var latestPrompt: String?
    public var recentToolNames: [String]
    public init(workingDirectory: String? = nil, folderName: String? = nil,
                initialPrompt: String? = nil, latestPrompt: String? = nil,
                recentToolNames: [String] = []) {
        self.workingDirectory = workingDirectory; self.folderName = folderName
        self.initialPrompt = initialPrompt; self.latestPrompt = latestPrompt
        self.recentToolNames = recentToolNames
    }
}

public protocol LabelSuggester: Sendable {
    var sourceTag: LabelSource { get }
    func suggestLabelID(for signals: SessionSignals, in catalog: WorkLabelCatalog) -> String?
}

public struct HeuristicLabelSuggester: LabelSuggester {
    public init() {}
    public var sourceTag: LabelSource { .heuristic }

    public func suggestLabelID(for signals: SessionSignals, in catalog: WorkLabelCatalog) -> String? {
        let haystack = [signals.initialPrompt, signals.latestPrompt, signals.folderName,
                        signals.workingDirectory]
            .compactMap { $0 }.joined(separator: " ").lowercased()

        var scores: [String: Int] = [:]
        for label in catalog.labels {
            let kwScore = label.keywords.reduce(0) { acc, kw in
                acc + (haystack.contains(kw.lowercased()) ? 1 : 0)
            }
            if kwScore > 0 { scores[label.id, default: 0] += kwScore }
        }

        let edits = signals.recentToolNames.filter { ["Edit", "Write", "MultiEdit"].contains($0) }.count
        if edits >= 3 { scores["builtin.coding", default: 0] += 1 }
        let runsTests = signals.recentToolNames.contains { $0.localizedCaseInsensitiveContains("test") }
        if runsTests { scores["builtin.debugging", default: 0] += 1 }

        return scores
            .filter { catalog.label(id: $0.key) != nil && $0.value > 0 }
            .max { a, b in a.value < b.value }?.key
    }
}

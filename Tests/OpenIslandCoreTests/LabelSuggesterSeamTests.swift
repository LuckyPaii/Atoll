import Testing
@testable import OpenIslandCore

struct LabelSuggesterSeamTests {
    struct SpySuggester: LabelSuggester {
        var sourceTag: LabelSource { .llm }
        final class Box: @unchecked Sendable { var called = false }
        let box = Box()
        func suggestLabelID(for s: SessionSignals, in c: WorkLabelCatalog) -> String? {
            box.called = true; return "builtin.coding"
        }
    }
    @Test func classifierUsesInjectedSuggesterAndSource() {
        let spy = SpySuggester()
        let c = SessionClassifier(suggester: spy)
        let r = c.classify(signals: SessionSignals(initialPrompt: "x"),
                           projectKey: "/k", projectDisplayName: "k",
                           manualLabelID: nil, catalog: .default, memory: ProjectLabelMemory())
        #expect(spy.box.called)
        #expect(r.source == .llm)
        #expect(r.labelID == "builtin.coding")
    }
}

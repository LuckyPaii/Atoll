import Testing
@testable import OpenIslandCore

struct HeuristicLabelSuggesterTests {
    let catalog = WorkLabelCatalog.default
    let s = HeuristicLabelSuggester()

    @Test func strategyFromInitialPrompt() {
        let sig = SessionSignals(initialPrompt: "帮我构思一下这个 feature 的方案")
        #expect(s.suggestLabelID(for: sig, in: catalog) == "builtin.strategy")
    }
    @Test func debuggingFromPrompt() {
        let sig = SessionSignals(initialPrompt: "这个测试一直报错，帮我修一下 bug")
        #expect(s.suggestLabelID(for: sig, in: catalog) == "builtin.debugging")
    }
    @Test func codingFromToolActivityWhenPromptAmbiguous() {
        let sig = SessionSignals(initialPrompt: "继续",
                                 recentToolNames: ["Edit", "Write", "Edit", "Edit"])
        #expect(s.suggestLabelID(for: sig, in: catalog) == "builtin.coding")
    }
    @Test func customLabelKeywordParticipates() {
        var c = catalog
        c.labels.append(.init(id: "custom.research", name: "调研", emoji: "🔬",
            colorHex: "#9AE6B4", isBuiltIn: false, keywords: ["调研", "research"]))
        let sig = SessionSignals(initialPrompt: "做个市场调研")
        #expect(s.suggestLabelID(for: sig, in: c) == "custom.research")
    }
    @Test func noSignalReturnsNil() {
        #expect(s.suggestLabelID(for: SessionSignals(), in: catalog) == nil)
    }
    @Test func sourceTagIsHeuristic() {
        #expect(s.sourceTag == .heuristic)
    }
}

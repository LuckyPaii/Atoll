import Testing
@testable import OpenIslandCore

struct SessionClassifierTests {
    let catalog = WorkLabelCatalog.default
    func sig(_ prompt: String) -> SessionSignals {
        SessionSignals(workingDirectory: "/tmp/x", folderName: "x", initialPrompt: prompt)
    }

    @Test func manualWins() {
        let c = SessionClassifier()
        var mem = ProjectLabelMemory(); mem.labelByProjectKey["/tmp/x"] = "builtin.coding"
        let r = c.classify(signals: sig("修 bug"), projectKey: "/tmp/x", projectDisplayName: "x",
                           manualLabelID: "builtin.writing", catalog: catalog, memory: mem)
        #expect(r.labelID == "builtin.writing")
        #expect(r.source == .manual)
    }
    @Test func stickyBeatsHeuristic() {
        let c = SessionClassifier()
        var mem = ProjectLabelMemory(); mem.labelByProjectKey["/tmp/x"] = "builtin.organizing"
        let r = c.classify(signals: sig("修 bug"), projectKey: "/tmp/x", projectDisplayName: "x",
                           manualLabelID: nil, catalog: catalog, memory: mem)
        #expect(r.labelID == "builtin.organizing")
        #expect(r.source == .sticky)
    }
    @Test func heuristicWhenNoMemory() {
        let c = SessionClassifier()
        let r = c.classify(signals: sig("修 bug 报错"), projectKey: "/tmp/x", projectDisplayName: "x",
                           manualLabelID: nil, catalog: catalog, memory: ProjectLabelMemory())
        #expect(r.labelID == "builtin.debugging")
        #expect(r.source == .heuristic)
    }
    @Test func unclassifiedFallback() {
        let c = SessionClassifier()
        let r = c.classify(signals: sig("继续"), projectKey: "/tmp/x", projectDisplayName: "x",
                           manualLabelID: nil, catalog: catalog, memory: ProjectLabelMemory())
        #expect(r.labelID == nil)
        #expect(r.source == .unclassified)
    }
    @Test func aliasOverridesDisplayName() {
        let c = SessionClassifier()
        var mem = ProjectLabelMemory(); mem.aliasByProjectKey["/tmp/x"] = "我的项目"
        let r = c.classify(signals: sig("继续"), projectKey: "/tmp/x", projectDisplayName: "x",
                           manualLabelID: nil, catalog: catalog, memory: mem)
        #expect(r.projectDisplayName == "我的项目")
    }
}

import Testing
@testable import OpenIslandCore

struct WorkLabelDefaultsTests {
    @Test func builtInDefaultsHaveFiveStableLabels() {
        let labels = WorkLabel.builtInDefaults
        #expect(labels.map(\.id) == [
            "builtin.strategy", "builtin.coding", "builtin.debugging",
            "builtin.organizing", "builtin.writing",
        ])
        let allBuiltIn = labels.allSatisfy(\.isBuiltIn)
        #expect(allBuiltIn)
        let allHaveKeywords = labels.allSatisfy { !$0.keywords.isEmpty }
        #expect(allHaveKeywords)
    }
}

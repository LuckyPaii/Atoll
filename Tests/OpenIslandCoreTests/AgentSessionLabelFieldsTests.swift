import Testing
import Foundation
@testable import OpenIslandCore

struct AgentSessionLabelFieldsTests {
    @Test func newFieldsDefaultNilAndSurviveCodableRoundTrip() throws {
        var s = AgentSession(id: "s1", title: "t", tool: .claudeCode,
                             phase: .running, summary: "", updatedAt: Date(timeIntervalSince1970: 0))
        #expect(s.projectKey == nil)
        #expect(s.workLabelID == nil)
        #expect(s.labelSource == nil)
        s.projectKey = "/repo/atoll"; s.workLabelID = "builtin.coding"; s.labelSource = .manual
        let data = try JSONEncoder().encode(s)
        let decoded = try JSONDecoder().decode(AgentSession.self, from: data)
        #expect(decoded.projectKey == "/repo/atoll")
        #expect(decoded.workLabelID == "builtin.coding")
        #expect(decoded.labelSource == .manual)
    }

    @Test func decodingLegacyJSONWithoutNewFields() throws {
        let legacy = #"{"id":"x","title":"t","tool":"claudeCode","attachmentState":"stale","phase":"running","summary":"","updatedAt":0,"firstSeenAt":0}"#
        let decoded = try JSONDecoder().decode(AgentSession.self, from: Data(legacy.utf8))
        #expect(decoded.workLabelID == nil)
    }
}

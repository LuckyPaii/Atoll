import Testing
import Foundation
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

struct WorkLabelCatalogStoreTests {
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("atoll-test-\(UUID().uuidString).json")
    }

    @Test func defaultCatalogSeedsBuiltIns() {
        #expect(WorkLabelCatalog.default.labels.map(\.id) == WorkLabel.builtInDefaults.map(\.id))
    }

    @Test func roundTripPersistsCustomLabel() throws {
        let url = tempURL(); defer { try? FileManager.default.removeItem(at: url) }
        let store = WorkLabelCatalogStore(fileURL: url)
        var catalog = WorkLabelCatalog.default
        catalog.labels.append(.init(id: "custom.research", name: "调研", emoji: "🔬",
            colorHex: "#9AE6B4", isBuiltIn: false, keywords: ["调研", "research"]))
        try store.save(catalog)
        let loaded = try store.load()
        #expect(loaded.label(id: "custom.research") != nil)
        #expect(loaded.labels.count == 6)
    }

    @Test func loadMissingFileReturnsDefault() throws {
        let store = WorkLabelCatalogStore(fileURL: tempURL())
        #expect(try store.load().labels.map(\.id) == WorkLabel.builtInDefaults.map(\.id))
    }

    @Test func loadMergesNewBuiltInsByID() throws {
        let url = tempURL(); defer { try? FileManager.default.removeItem(at: url) }
        let store = WorkLabelCatalogStore(fileURL: url)
        try store.save(WorkLabelCatalog(labels: [WorkLabel.builtInDefaults[0],
            .init(id: "custom.x", name: "X", emoji: "✳️", colorHex: "#fff", isBuiltIn: false, keywords: [])]))
        let loaded = try store.load()
        let allBuiltInsPresent = WorkLabel.builtInDefaults.allSatisfy { d in loaded.labels.contains { $0.id == d.id } }
        #expect(allBuiltInsPresent)
        #expect(loaded.label(id: "custom.x") != nil)
    }
}

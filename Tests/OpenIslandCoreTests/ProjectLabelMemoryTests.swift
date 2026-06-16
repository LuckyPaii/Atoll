import Testing
import Foundation
@testable import OpenIslandCore

struct ProjectLabelMemoryTests {
    private func tempURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("atoll-mem-\(UUID().uuidString).json")
    }

    @Test func roundTrip() throws {
        let url = tempURL(); defer { try? FileManager.default.removeItem(at: url) }
        let store = ProjectLabelMemoryStore(fileURL: url)
        var mem = ProjectLabelMemory()
        mem.labelByProjectKey["/repo/atoll"] = "builtin.coding"
        mem.aliasByProjectKey["/repo/atoll"] = "Atoll 主仓"
        try store.save(mem)
        let loaded = try store.load()
        #expect(loaded.labelByProjectKey["/repo/atoll"] == "builtin.coding")
        #expect(loaded.aliasByProjectKey["/repo/atoll"] == "Atoll 主仓")
    }

    @Test func loadMissingFileReturnsEmpty() throws {
        let store = ProjectLabelMemoryStore(fileURL: tempURL())
        let isEmpty = try store.load().labelByProjectKey.isEmpty
        #expect(isEmpty)
    }
}

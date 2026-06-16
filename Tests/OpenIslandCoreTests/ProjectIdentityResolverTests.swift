import Testing
import Foundation
@testable import OpenIslandCore

struct ProjectIdentityResolverTests {
    @Test func gitRootBecomesKeyAndName() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("atoll-proj-\(UUID().uuidString)")
        let nested = root.appendingPathComponent("Sources/Deep")
        try fm.createDirectory(at: nested, withIntermediateDirectories: true)
        try fm.createDirectory(at: root.appendingPathComponent(".git"), withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }
        ProjectIdentityResolver.resetCacheForTests()

        let id = ProjectIdentityResolver.identity(for: nested.path)
        #expect(id.key == root.standardizedFileURL.path)
        #expect(id.displayName == root.lastPathComponent)
    }

    @Test func nonGitFallsBackToFolder() {
        ProjectIdentityResolver.resetCacheForTests()
        let id = ProjectIdentityResolver.identity(for: "/tmp/some/loose-folder")
        #expect(id.displayName == "loose-folder")
        #expect(id.key == URL(fileURLWithPath: "/tmp/some/loose-folder").standardizedFileURL.path)
    }
}

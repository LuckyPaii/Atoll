import Foundation

public struct ProjectIdentity: Equatable, Sendable {
    public var key: String
    public var displayName: String
    public init(key: String, displayName: String) {
        self.key = key; self.displayName = displayName
    }
}

public enum ProjectIdentityResolver {
    private static let cache = TimedCache<String, ProjectIdentity>(ttl: 30)

    public static func identity(for cwd: String) -> ProjectIdentity {
        cache.value(for: cwd, compute: uncachedIdentity(for:))
    }

    private static func uncachedIdentity(for cwd: String) -> ProjectIdentity {
        let fm = FileManager.default
        var dir = URL(fileURLWithPath: cwd).standardizedFileURL
        while true {
            if fm.fileExists(atPath: dir.appendingPathComponent(".git").path) {
                return ProjectIdentity(key: dir.path, displayName: dir.lastPathComponent)
            }
            let parent = dir.deletingLastPathComponent()
            if parent.path == dir.path { break }
            dir = parent
        }
        let url = URL(fileURLWithPath: cwd).standardizedFileURL
        let name = WorkspaceNameResolver.workspaceName(for: cwd)
        return ProjectIdentity(key: url.path, displayName: name)
    }

    static func resetCacheForTests() { cache.removeAll() }
}

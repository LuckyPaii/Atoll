import Foundation

public struct ProjectLabelMemory: Equatable, Codable, Sendable {
    public var labelByProjectKey: [String: String]
    public var aliasByProjectKey: [String: String]
    public init(labelByProjectKey: [String: String] = [:],
                aliasByProjectKey: [String: String] = [:]) {
        self.labelByProjectKey = labelByProjectKey
        self.aliasByProjectKey = aliasByProjectKey
    }
}

public final class ProjectLabelMemoryStore: @unchecked Sendable {
    public let fileURL: URL
    private let fileManager: FileManager

    public static var defaultFileURL: URL {
        CodexSessionStore.defaultDirectoryURL.appendingPathComponent("atoll-project-memory.json")
    }

    public init(fileURL: URL = ProjectLabelMemoryStore.defaultFileURL,
                fileManager: FileManager = .default) {
        self.fileURL = fileURL; self.fileManager = fileManager
    }

    public func load() throws -> ProjectLabelMemory {
        guard fileManager.fileExists(atPath: fileURL.path) else { return ProjectLabelMemory() }
        return try JSONDecoder().decode(ProjectLabelMemory.self, from: Data(contentsOf: fileURL))
    }

    public func save(_ memory: ProjectLabelMemory) throws {
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(memory).write(to: fileURL, options: .atomic)
    }
}

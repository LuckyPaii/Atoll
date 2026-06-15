import Foundation

public struct WorkLabelCatalog: Equatable, Codable, Sendable {
    public var labels: [WorkLabel]
    public init(labels: [WorkLabel]) { self.labels = labels }

    public func label(id: String) -> WorkLabel? { labels.first { $0.id == id } }

    public static var `default`: WorkLabelCatalog {
        WorkLabelCatalog(labels: WorkLabel.builtInDefaults)
    }

    /// Re-add any built-in labels missing from the current version (upgrade-safe),
    /// preserving the user's existing edits and custom labels.
    public func mergingMissingBuiltIns() -> WorkLabelCatalog {
        var result = labels
        for builtIn in WorkLabel.builtInDefaults where !result.contains(where: { $0.id == builtIn.id }) {
            result.append(builtIn)
        }
        return WorkLabelCatalog(labels: result)
    }
}

public final class WorkLabelCatalogStore: @unchecked Sendable {
    public let fileURL: URL
    private let fileManager: FileManager

    public static var defaultFileURL: URL {
        CodexSessionStore.defaultDirectoryURL.appendingPathComponent("atoll-work-labels.json")
    }

    public init(fileURL: URL = WorkLabelCatalogStore.defaultFileURL,
                fileManager: FileManager = .default) {
        self.fileURL = fileURL; self.fileManager = fileManager
    }

    public func load() throws -> WorkLabelCatalog {
        guard fileManager.fileExists(atPath: fileURL.path) else { return .default }
        let data = try Data(contentsOf: fileURL)
        let catalog = try JSONDecoder().decode(WorkLabelCatalog.self, from: data)
        return catalog.mergingMissingBuiltIns()
    }

    public func save(_ catalog: WorkLabelCatalog) throws {
        try fileManager.createDirectory(at: fileURL.deletingLastPathComponent(),
                                        withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(catalog).write(to: fileURL, options: .atomic)
    }
}

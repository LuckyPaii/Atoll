import Foundation

// MARK: - Config

public struct LLMLabelConfig: Equatable, Sendable {
    public var endpoint: URL
    public var apiKey: String
    public var model: String

    public init(endpoint: URL, apiKey: String, model: String) {
        self.endpoint = endpoint
        self.apiKey = apiKey
        self.model = model
    }
}

// MARK: - Thread-safe cache (actor)

private actor LLMLabelCache {
    private var storage: [String: String] = [:]
    func get(_ key: String) -> String? { storage[key] }
    func set(_ key: String, value: String) { storage[key] = value }
}

// MARK: - Suggester

/// Non-blocking LLM-backed label suggester.
///
/// `suggestLabelID(for:in:)` is called synchronously during view rendering.
/// On a cache miss it returns `nil` immediately and launches a detached `Task`
/// to perform the network round-trip. The result is stored in an in-memory
/// cache keyed on a stable project-level signal; a subsequent render call
/// (triggered by any state change) will find the cached value.
///
/// Fail-open: any network or parse failure leaves the cache empty and returns nil.
public final class LLMLabelSuggester: LabelSuggester, @unchecked Sendable {

    public var sourceTag: LabelSource { .llm }

    private let config: LLMLabelConfig
    private let cache = LLMLabelCache()

    /// Synchronous read-only cache snapshot, guarded by NSLock for the sync callsite.
    private let syncLock = NSLock()
    private var syncCache: [String: String] = [:]

    public init(config: LLMLabelConfig) {
        self.config = config
    }

    public func suggestLabelID(for signals: SessionSignals, in catalog: WorkLabelCatalog) -> String? {
        let key = cacheKey(for: signals)

        // Synchronous cache check (NSLock, not crossing async boundary).
        let cached: String? = syncLock.withLock { syncCache[key] }
        if let cached { return cached }

        // Cache miss — fire-and-forget fetch; return nil now.
        Task.detached(priority: .utility) { [weak self] in
            await self?.fetchAndCache(key: key, signals: signals, catalog: catalog)
        }
        return nil
    }

    // MARK: - Private

    private func cacheKey(for signals: SessionSignals) -> String {
        signals.workingDirectory ?? signals.folderName ?? signals.initialPrompt ?? ""
    }

    private func fetchAndCache(
        key: String,
        signals: SessionSignals,
        catalog: WorkLabelCatalog
    ) async {
        guard let labelID = await fetchLabelID(signals: signals, catalog: catalog, config: config) else { return }
        await cache.set(key, value: labelID)
        syncLock.withLock { syncCache[key] = labelID }
    }

    private func fetchLabelID(
        signals: SessionSignals,
        catalog: WorkLabelCatalog,
        config: LLMLabelConfig
    ) async -> String? {
        let labelLines = catalog.labels
            .map { "\($0.id): \($0.name)" }
            .joined(separator: "\n")

        let context = [
            signals.workingDirectory,
            signals.folderName,
            signals.initialPrompt,
            signals.latestPrompt,
        ].compactMap { $0 }.joined(separator: " | ")

        let systemPrompt = """
            You are a work-type classifier for a developer's coding session.
            Given the session context, pick EXACTLY ONE label id from the list below.
            Reply with only the label id — no other text, no punctuation, no explanation.

            Available labels:
            \(labelLines)
            """

        let userMessage = context.isEmpty ? "classify this session" : context

        let body: [String: Any] = [
            "model": config.model,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userMessage],
            ],
            "max_tokens": 32,
            "temperature": 0,
        ]

        guard let bodyData = try? JSONSerialization.data(withJSONObject: body) else { return nil }

        var request = URLRequest(url: config.endpoint, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(config.apiKey)", forHTTPHeaderField: "Authorization")
        request.httpBody = bodyData

        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }

        // Parse OpenAI-compatible chat completion response.
        guard
            let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let choices = json["choices"] as? [[String: Any]],
            let first = choices.first,
            let message = first["message"] as? [String: Any],
            let content = message["content"] as? String
        else { return nil }

        let candidate = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let validIDs = catalog.labels.map(\.id)
        guard validIDs.contains(candidate) else { return nil }
        return candidate
    }
}

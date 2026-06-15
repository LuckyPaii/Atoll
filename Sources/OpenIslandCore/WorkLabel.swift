import Foundation

public enum LabelSource: String, Codable, Sendable {
    case heuristic, sticky, manual, llm, unclassified
}

public struct WorkLabel: Identifiable, Equatable, Codable, Sendable {
    public var id: String
    public var name: String
    public var emoji: String
    public var colorHex: String
    public var isBuiltIn: Bool
    public var keywords: [String]

    public init(id: String, name: String, emoji: String, colorHex: String,
                isBuiltIn: Bool, keywords: [String]) {
        self.id = id; self.name = name; self.emoji = emoji
        self.colorHex = colorHex; self.isBuiltIn = isBuiltIn; self.keywords = keywords
    }
}

public extension WorkLabel {
    static let builtInDefaults: [WorkLabel] = [
        .init(id: "builtin.strategy", name: "策略讨论", emoji: "🧠", colorHex: "#B9A6FF",
              isBuiltIn: true, keywords: ["构思", "方案", "讨论", "设计", "策略", "brainstorm", "plan", "design"]),
        .init(id: "builtin.coding", name: "写码", emoji: "⌨️", colorHex: "#C89BFF",
              isBuiltIn: true, keywords: ["实现", "写", "加功能", "feature", "implement", "build", "add"]),
        .init(id: "builtin.debugging", name: "调试", emoji: "🐛", colorHex: "#FF8A8A",
              isBuiltIn: true, keywords: ["修", "报错", "bug", "fix", "debug", "error", "失败", "崩溃"]),
        .init(id: "builtin.organizing", name: "文件夹整理", emoji: "🗂️", colorHex: "#FFD27C",
              isBuiltIn: true, keywords: ["整理", "归类", "重命名", "organize", "rename", "move", "清理"]),
        .init(id: "builtin.writing", name: "文档写作", emoji: "📝", colorHex: "#7CC4FF",
              isBuiltIn: true, keywords: ["文档", "总结", "文案", "doc", "write", "readme", "report", "报告"]),
    ]
}

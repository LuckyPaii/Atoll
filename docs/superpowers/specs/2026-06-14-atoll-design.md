# Atoll — 会分类的灵动岛 · 设计文档

- **状态**: 已定稿，待实现
- **日期**: 2026-06-14
- **基线**: fork 自 Open Island（`vibe_island_task_stack`）
- **代号**: Atoll（环礁——一圈小岛环绕，呼应"把分散的 session 聚成有结构的整体"）

## 1. 背景与问题

Open Island 在 notch / 顶栏监控本地 AI 编码 agent：显示状态、收 permission、跳回终端。但当用户同时开多个 session（Claude Code 构思、Cursor 写码、Cowork 整理文档……），灵动岛只能回答"有哪些 agent 在跑、谁要 permission"，**答不上"这条 session 在为哪个项目、做哪类活儿"**。

Atoll 给每条 session 自动标注两个维度：

1. **项目分组** — 这条 session 属于哪个 repo / 工作文件夹
2. **工作类型标签** — 在做哪类活儿（策略讨论 / 写码 / 调试 / 文件夹整理 / 文档写作 …）

让用户展开岛后一眼分清并管理并行工作。

## 2. 已确认的设计决策

| 议题 | 决策 |
|---|---|
| 分组模型 | **项目当主轴 + 工作类型当标签**（外层按项目折叠，每行挂一个彩色标签徽标） |
| 标签推断 | **本地启发式打底 + 手动可改 + LLM 增强(默认关闭、可选)** |
| 标签词表 | **内置默认 + 完全可自定义**（改名/改色/增/删） |
| 自定义标签如何自动化 | **"记住你的纠正"**：手动改一次 → 记住"项目 → 标签"，下次同项目自动套用（纯本地、零配置） |
| 项目分组粒度 | **一个文件夹（git 根优先）= 一个项目组**；跨文件夹合并不在本期 |
| 开发节奏 | **不切 MVP，一次性完整开发** |
| 收起态岛(notch pill) | 本期不动，分组只在展开面板内 |

## 3. 数据模型（`OpenIslandCore`，全部 `Sendable + Codable`）

### 3.1 `WorkLabel`
工作类型标签。
- `id: String`（稳定标识，内置标签用固定 id）
- `name: String`
- `emoji: String`
- `colorHex: String`
- `isBuiltIn: Bool`
- `keywords: [String]`（启发式触发词；内置标签预置，自定义标签可空——空则只靠"记忆"自动化）

**内置默认（5 个）**：🧠 策略讨论、⌨️ 写码、🐛 调试、🗂️ 文件夹整理、📝 文档写作。

### 3.2 `WorkLabelCatalog`
用户的标签集合 = 内置默认 + 用户自定义/改动。本地持久化。用户对内置标签的改名/改色/删除以覆盖记录形式存储，保证升级时默认集合可演进。

### 3.3 `ProjectGroup`
- `key: String` — 由 `workingDirectory` 解析出的稳定 key：向上找最近 git 根目录；无 git 则取该文件夹路径。
- `displayName: String` — 默认 = 目录 basename，可被别名覆盖。
- 派生而来，不单独持久化整对象；别名单独存（见 3.5）。

### 3.4 `AgentSession` 新增标注字段
- `projectKey: String?`
- `workLabelID: String?`
- `labelSource: LabelSource?`（`.heuristic / .sticky / .manual / .llm`）

这些是**分类阶段写入的派生字段**，发生在 `SessionState.apply(_:)` 之后，不改动既有的单一真相源约定。

### 3.5 持久化（仿现有 registry 模式，App Support 目录下 JSON）
- **标签目录** `WorkLabelCatalog`
- **项目记忆** `ProjectLabelMemory`：`projectKey → labelID` 的映射（手动纠正写入）
- **项目别名** `projectKey → displayName`

## 4. 分类引擎 `SessionClassifier`（新增纯函数，可单测）

输入：session 信号 + `WorkLabelCatalog` + `ProjectLabelMemory`。
输出：`(projectKey, workLabelID, labelSource)`。

### 4.1 项目 key 解析
`workingDirectory` → 向上查找 `.git` → 命中则取 git 根为 key、basename 为名；未命中取目录本身。别名优先于 basename 显示。

### 4.2 工作标签优先级（从高到低）
1. **手动（本次 session 当前）** — 用户在本 session 直接选定，最高优先，不被自动覆盖。
2. **记忆（此项目）** — `ProjectLabelMemory[projectKey]` 命中。
3. **启发式初猜** — 见 4.3。
4. **未分类** — 兜底。

### 4.3 启发式打分
对以下信号做关键词/模式打分，取最高分标签：
- `initialUserPromptText` 第一句（动词：构思/方案/讨论/设计 → 策略讨论；实现/加功能/写 → 写码；修/报错/bug/fix → 调试；整理/归类/重命名 → 文件夹整理；写文档/总结/文案 → 文档写作）
- folder 名关键词
- 工具活动模式：频繁 Edit/Write → 写码；长对话且几乎不改文件 → 策略讨论；反复跑测试命令 → 调试；大量文件移动/重命名 → 文件夹整理
- 自定义标签的 `keywords` 同样参与打分

低置信或并列 → 落到"未分类"，等用户手动指定。

### 4.4 "记住你的纠正"
用户在选择器里改标签并开启「记住此项目」→ 写入 `ProjectLabelMemory[projectKey] = labelID`，`labelSource = .manual`。此后同 `projectKey` 的新 session 命中记忆（`.sticky`）自动套用。这是自定义标签获得自动化的主要途径。

## 5. LLM 增强层（本期实现，**默认关闭**）

- 抽象出 `LabelSuggester` 协议：`func suggest(for: SessionClassificationContext) -> WorkLabelID?`
- 默认实现 = 4.3 的启发式，零依赖、即时。
- 可选实现 = LLM：把 session 的脱敏上下文摘要 + 当前标签集合喂给模型，让它在**用户已有标签里选一个**（而非自由生成，保证可聚合）。
- **约束**：默认关闭；仅当用户在设置里开启并自配 API key 或指向本地模型时生效；关闭时绝不发任何网络请求——守住 local-first。
- LLM 只替换"启发式初猜"这一档（即 `.llm` 取代 `.heuristic`）；手动与记忆仍优先于它，优先级不变。

## 6. UI（`OpenIslandApp`，展开面板）

- session 行**按 `projectKey` 折叠分组**；组头显示项目名（别名可点击编辑）+ 数量。
- 每行一个**彩色工作标签徽标**；点徽标弹出**类别选择器**：列出全部标签 + "＋ 新建标签" + 「记住此项目」开关。
- **标签管理页**（轻量设置）：内置/自定义标签的增删改名改色；自定义标签可填 keywords。
- LLM 开关 + key 配置入口放在设置内，默认关闭并有 local-first 说明。

## 7. 数据流

```
agent hook / 进程发现 → AppModel → SessionState.apply(event)
   → SessionClassifier(session, catalog, memory)  ← 新增
   → 写入 projectKey / workLabelID / labelSource
   → 展开面板按 projectKey 分组渲染、按 workLabelID 上色

用户点徽标改标签(+记住)
   → 更新本 session(.manual) + 写 ProjectLabelMemory
   → 重新分类受影响 session
```

## 8. 明确的非目标（本期不做）

- 跨多个文件夹合并成一个命名项目（fast-follow）
- 收起态 notch pill 的分组/配色变化
- 工作类型的统计/报表

## 9. 测试

`SessionClassifier` 为纯函数 → `swift test` 覆盖：
- git 根解析 / 无 git 回退
- 启发式关键词打分（各内置标签 + 自定义 keywords）
- 优先级：手动 > 记忆 > 启发式 > 未分类
- 记忆写入后同项目自动套用
- LLM 关闭时不产生网络调用（注入假 `LabelSuggester` 验证 seam）

UI 层按现有手动验证约定（`swift run OpenIslandApp` / dev app）核对分组与徽标渲染。

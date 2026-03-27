# TIL Best Practices

## 什么是 TIL (Today I Learned)

TIL 是一种轻量级知识管理方法，用于记录每天学到的新知识点。每个 TIL 笔记应该是：

- ✅ **原子化**：一个笔记只记录一个知识点
- ✅ **可执行**：包含代码示例或具体步骤
- ✅ **自解释**：上下文完整，无需外部参考也能理解
- ✅ **可检索**：有清晰的标题、标签和分类

---

## TIL 写作原则

### 1. 标题命名规范

```markdown
# 格式：TIL-YYYY-MM-DD-<topic-slug>

✅ 好的标题：
- TIL-2026-03-27-go-wait-timeout
- TIL-2026-03-27-obsidian-dataview-queries
- TIL-2026-03-27-docker-healthcheck-grace-period

❌ 避免：
- TIL-2026-03-27-一些想法  (太模糊)
- TIL-2026-03-27  (没有主题)
```

### 2. 内容结构模板

#### 代码类 TIL

```markdown
---
type: til
created: 2026-03-27T23:48:00+08:00
language: go
topic: WaitTimeout 新方法
category: backend
tags:
  - til
  - go
  - concurrency
level: intermediate
source: official-docs
---

# Today I Learned: WaitTimeout 新方法

## 概述
Go 1.26 新增了 `sync.WaitGroup.WaitTimeout` 方法，简化超时等待模式。

## 代码示例

\`\`\`go
var wg sync.WaitGroup
wg.Add(2)

go func() {
    defer wg.Done()
    time.Sleep(1 * time.Second)
}()

go func() {
    defer wg.Done()
    time.Sleep(2 * time.Second)
}()

// 最多等待 1.5 秒
if !wg.WaitTimeout(1500 * time.Millisecond) {
    log.Println("Timeout, some goroutines still running")
}
\`\`\`

## 关键点

1. **核心概念**
   - 替代了手动 `select` + `time.After` 模式
   - 返回 `false` 表示超时，而非 panic

2. **适用场景**
   - 需要超时控制的并发任务
   - 优雅关闭时的等待超时

3. **注意事项**
   - 超时后 goroutine 仍在运行，需要额外处理
   - 不适用于需要强制终止的场景

## 相关资源

- [[Go 并发模式]]
- [[sync.WaitGroup 源码分析]]

## 参考链接

- [Go 1.26 Release Notes](https://go.dev/doc/go1.26)
```

#### 概念类 TIL

```markdown
---
type: til
created: 2026-03-27T23:48:00+08:00
language: text
topic: PARA 方法
category: productivity
tags:
  - til
  - productivity
  - knowledge-management
---

# Today I Learned: PARA 方法

## 概述
PARA 是 Tiago Forte 提出的知识组织方法，将信息分为四个类别：Projects, Areas, Resources, Archives。

## 核心概念

1. **Projects（项目）**
   - 有明确目标和截止日期
   - 例如："完成 v2.0 发布"、"写一篇博客"

2. **Areas（领域）**
   - 持续维护的责任区域
   - 例如："健康"、"财务"、"技能提升"

3. **Resources（资源）**
   - 未来可能有用的参考资料
   - 例如："技术文档"、"设计灵感"

4. **Archives（归档）**
   - 不再活跃的内容
   - 例如："已完成项目"、"历史记录"

## 适用场景

- 知识库整理（Obsidian, Notion）
- 文件夹组织
- 任务管理

## 注意事项

- PARA 是动态的：项目完成后移至 Archives
- 不要过度分类：保持简单
- 定期回顾：每周重新组织

## 相关资源

- [[Zettelkasten 方法]]
- [[知识管理系统设计]]
```

---

## 代码片段管理

### 代码长度控制

| 代码长度 | 建议 |
|---------|------|
| < 10 行 | 直接嵌入正文 |
| 10-30 行 | 使用代码块 |
| > 30 行 | 只展示核心部分，完整代码放在附录 |

### 代码注释规范

```go
// ❌ 不好：过度注释
wg.Add(1)        // 增加计数器
defer wg.Done()  // 减少计数器

// ✅ 好：注释解释 "为什么"
// 使用 WaitTimeout 而非手动 select，
// 因为标准库实现更高效
if !wg.WaitTimeout(timeout) {
    log.Warn("Timeout waiting for goroutines")
}
```

---

## 标签系统

### 层级标签

```yaml
# ✅ 推荐：层级标签
tags:
  - til
  - go/concurrency
  - go/stdlib
  - backend

# ❌ 避免：扁平标签
tags:
  - til
  - go
  - concurrency
  - stdlib
  - backend
```

### 语言标签映射

| 语言 | 标签 |
|------|------|
| Go | `go`, `backend` |
| TypeScript | `typescript`, `frontend` |
| Python | `python`, `data-science` |
| Rust | `rust`, `systems` |
| SQL | `sql`, `database` |
| Bash | `bash`, `devops` |

---

## TIL 与 Zettelkasten 整合

### Fleeting Note → TIL → Permanent Note

```
0-Inbox/灵感-20260327-2345.md
    ↓ (加工)
3-Resources/TIL/TIL-2026-03-27-go-wait-timeout.md
    ↓ (提炼)
Zettelkasten/Permanent-Notes/并发超时控制模式.md
```

### 转换时机

| 阶段 | 条件 | 操作 |
|------|------|------|
| Fleeting → TIL | 技术发现，有代码示例 | 使用 `obsidian-til create` |
| TIL → Permanent | 多次引用，概念成熟 | 提炼为抽象概念笔记 |

---

## 检索与回顾

### Dataview 查询

```dataview
TABLE
  topic as "主题",
  created as "日期",
  language as "语言",
  category as "分类"
FROM "3-Resources/TIL"
WHERE language = "go"
SORT created DESC
LIMIT 10
```

### 定期回顾

| 频率 | 操作 |
|------|------|
| 每周 | 浏览本周 TIL，标记值得深化的 |
| 每月 | 统计各语言/分类的 TIL 数量 |
| 每季度 | 将高频 TIL 转换为 Permanent Note |

---

## 常见陷阱

### ❌ 陷阱 1：过度记录

```markdown
# ❌ 不好：琐碎信息
TIL：今天知道了 `ls -la` 可以显示隐藏文件

# ✅ 好：有价值的知识点
TIL：`ls -la` 与 `ls -laG` 在 macOS 上的区别，
后者不显示 group，输出更简洁
```

### ❌ 陷阱 2：缺少上下文

```markdown
# ❌ 不好：无上下文
TIL：使用 `context.WithTimeout`

# ✅ 好：完整上下文
TIL：在 HTTP handler 中使用 `context.WithTimeout`
防止慢客户端占用资源，配合 `http.Server` 的
`WriteTimeout` 实现双重超时保护
```

### ❌ 陷阱 3：不写代码示例

```markdown
# ❌ 不好：纯文字描述
TIL：Go 的 WaitTimeout 可以设置超时

# ✅ 好：包含代码示例
TIL：Go 的 WaitTimeout 使用示例（见上文代码）
```

---

## 工具集成

### 与 obsidian-capture 集成

```bash
# 快速捕获 → 转换为 TIL
用户: 记录: Go 1.26 新增了 sync.WaitGroup.WaitTimeout 方法
Bot: [使用 obsidian-capture]
用户: 转换为 TIL
Bot: [使用 obsidian-til create]
```

### 与 obsidian-graph 集成

```bash
# 发现 TIL 知识孤岛
obsidian-graph analyze --type=til --islands

# 输出：
# 发现 3 个 TIL 孤岛：
# - TIL-2026-03-20-docker-network（无关联）
# - TIL-2026-03-21-python-logging（无关联）
# - TIL-2026-03-25-rust-ownership（无关联）
```

---

## 参考资源

- [TIL GitHub Collection](https://github.com/search?q=topic%3Atil&type=Repositories)
- [Go TIL Examples](https://github.com/jbranchaud/til)
- [Knowledge Management Best Practices](https://fortelabs.com/blog/para-method/)

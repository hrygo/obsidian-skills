# Obsidian YAML Frontmatter Best Practices (2026)

## ✅ 推荐格式

### 1. 标签 (Tags)

**正确做法 - 使用 YAML list 格式：**

```yaml
---
tags:
  - 技术/Obsidian
  - 灵感/AI
  - 待处理
---
```

**错误做法 - 使用字符串：**

```yaml
---
tags: "技术/Obsidian, 灵感/AI, 待处理"  # ❌ 这是字符串，不是列表
---
```

**使用 Obsidian CLI 设置：**

```bash
# ✅ 正确
tags="技术/Obsidian,灵感/AI,待处理"
obsidian property:set name="tags" value="$tags" type=list file="笔记"

# ❌ 错误（会生成字符串）
obsidian property:set name="tags" value="$tags" file="笔记"
```

---

### 2. 日期格式

**推荐 - ISO 8601 标准：**

```yaml
---
created: 2026-03-27T21:45:00Z
updated: 2026-03-27
due_date: 2026-04-15
---
```

**避免 - 不一致的格式：**

```yaml
---
created: "2026/03/27"  # ❌ 非标准
updated: March 27, 2026  # ❌ 难以解析
---
```

---

### 3. 完整属性模板

```yaml
---
type: fleeting-note
title: AI 知识图谱分析 - 灵感
created: 2026-03-27T21:45:00Z
updated: 2026-03-27
tags:
  - 灵感/AI
  - 技术/Obsidian
  - 待处理
status: inbox
source: quick-capture
related:
  - "[[知识图谱分析方法]]"
  - "[[Obsidian 插件开发]]"
---
```

---

## 🏷️ 标签层级最佳实践

### 推荐的标签层级结构

```
#类型/子类型
  - #灵感/AI
  - #技术/Obsidian/插件
  - #项目/HotPlex
  - #学习/Go/并发
  - #会议/产品迭代
  - #状态/进行中
  - #优先级/高
```

### 标签命名规范

| 类型 | 格式 | 示例 |
|------|------|------|
| **内容类型** | `#类型/...` | #灵感/AI, #技术/Obsidian |
| **项目** | `#项目/...` | #项目/HotPlex, #项目/v2.0 |
| **状态** | `#状态/...` | #状态/进行中, #状态/待处理 |
| **优先级** | `#优先级/...` | #优先级/高, #优先级/中 |
| **领域** | `#领域/...` | #领域/前端, #领域/后端 |
| **时间** | `#时间/...` | #时间/2026/Q1 |

### 避免的标签模式

❌ **过度嵌套：** `#技术/前端/框架/React/Hooks/useState` (太深)
❌ **模糊标签：** `#重要`, `#待办`, `#stuff` (不明确)
❌ **重复标签：** `#react` 和 `#React` (大小写不一致)

---

## 📋 常见属性类型

### type (笔记类型)

```yaml
type: fleeting-note  # 瞬时笔记
type: permanent-note  # 永久笔记
type: literature-note  # 文献笔记
type: project  # 项目
type: til  # Today I Learned
type: meeting  # 会议记录
type: brainstorm  # 头脑风暴
```

### status (状态)

```yaml
status: inbox  # 收件箱
status: in-progress  # 进行中
status: completed  # 已完成
status: archived  # 已归档
status: on-hold  # 暂停
```

### priority (优先级)

```yaml
priority: 高  # 或: high, ⏫
priority: 中  # 或: medium, 🔼
priority: 低  # 或: low, 🔽
```

---

## 🔗 关联属性

### related (相关笔记)

```yaml
related:
  - "[[知识图谱分析方法]]"
  - "[[Obsidian 插件开发]]"
  - "[[AI 辅助知识管理]]"
```

### source (来源)

```yaml
source: quick-capture
source: meeting
source: article
source: book
source: https://example.com/article
```

---

## 🛠️ CLI 命令速查

### 设置多个属性

```bash
# 一次性设置（性能更好）
obsidian create \
  name="笔记名称" \
  content="内容" \
  --property tags="tag1,tag2,tag3" \
  --property type="fleeting-note" \
  --property status="inbox" \
  --property created="$(date -Iseconds)" \
  silent
```

### 更新单个属性

```bash
obsidian property:set name="tags" value="新标签1,新标签2" type=list file="笔记"
```

### 获取属性

```bash
tags=$(obsidian property:get name="tags" file="笔记")
```

---

## 📚 参考资料

- [Obsidian YAML Frontmatter 官方文档](https://help.obsidian.md/Advanced+topics/YAML+front+matter)
- [Obsidian Properties 指南](https://help.obsidian.md/Editing+and+formatting/Properties)
- [Dataview 查询语法](https://blacksmithgu.github.io/obsidian-dataview/)

---

## 🎯 快速检查清单

在创建/更新笔记时，确保：

- [ ] 使用 YAML list 格式定义 tags
- [ ] 日期使用 ISO 8601 格式
- [ ] 标签使用层级结构（`#类型/子类型`）
- [ ] 包含 `type` 和 `status` 属性
- [ ] related 使用 `[[]]` 格式
- [ ] 使用 CLI `type=list` 参数设置列表属性

---

**版本：** 1.0.0 (2026-03-27)
**更新日志：**
- 2026-03-27: 初始版本，基于 Obsidian 2026 最佳实践

# Project Templates Reference

> Templates for obsidian-project skill. Use these as output patterns when generating notes.

---

## 1. Project Kickoff (项目启动)

### YAML Frontmatter

```yaml
---
type: project
status: active
priority: 高|中|低
created: 2026-03-28T10:00:00Z
start_date: 2026-03-28
target_date: 2026-04-28
tags:
  - project
  - 技术
  - active
related_areas:
  - "[[责任领域]]"
---
```

### Note Structure

```markdown
# 项目: {name}

> 创建: {date} | 状态: active | 优先级: {emoji}

## 概述
### 背景
### 目标
### 范围

## 任务清单
### Phase 1: 规划
### Phase 2: 执行
### Phase 3: 收尾

## 进度追踪
(Dataview TASK query)

## 里程碑
(Milestone table)

## 相关资源
## 时间线
(Mermaid gantt)

## 更新日志
```

---

## 2. Progress Report (进度报告)

### Weekly Report Template

```markdown
📊 周报: {project_name} | {week_range}

## 本周完成
- [x] {task} ✅ {date}

## 本周进行中
- [ ] {task} 📅 {due} {priority}

## 下周计划
- [ ] {task} 📅 {due}

## 风险/阻塞
| 风险 | 影响 | 措施 |
|------|------|------|

## 数据看板
| 指标 | 本周 | 累计 |
|------|------|------|
| 完成任务 | {n} | {n} |
| 剩余任务 | {n} | {n} |
| 完成率 | {x}% | {x}% |
```

### Dataview Queries for Reports

```dataview
// Incomplete tasks sorted by priority
TASK FROM "1-Projects/{slug}"
WHERE !completed
SORT priority DESC, due ASC
```

```dataview
// Completed this week
TASK FROM "1-Projects/{slug}"
WHERE completed AND file.day >= date(today) - dur(7 days)
SORT completed DESC
```

```dataview
// Completion rate table
TABLE
  length(filter(file.tasks, (t) => t.completed)) as "已完成",
  length(file.tasks) as "总任务",
  round(length(filter(file.tasks, (t) => t.completed)) / length(file.tasks) * 100) + "%" as "进度"
FROM "1-Projects/{slug}"
```

---

## 3. Project Summary (项目总结)

### Archive Template

```markdown
---
type: project-summary
project: "{original_project}"
status: completed
archived: {date}
total_days: {n}
---

# 项目总结: {name}

## 统计
| 指标 | 数值 |
|------|------|
| 总任务 | {n} |
| 项目周期 | {n} 天 |
| 完成日期 | {date} |

## 关键成果
1. {outcome}
2. {outcome}
3. {outcome}

## 经验教训
### 做得好
- {lesson}

### 可改进
- {lesson}

## 未来参考
下次类似项目:
1. {suggestion}

---
#项目总结 #归档
```

### Archive Process

1. Set status to `completed`, add `completed_date` and `archived_date`
2. Move to `4-Archives/Projects/{year}/`
3. Generate summary note alongside archived project

---

## 4. Task Syntax Reference (Tasks Plugin)

| Syntax | Meaning | Example |
|--------|---------|---------|
| `- [ ]` | Todo | `- [ ] 实现功能` |
| `- [x]` | Done | `- [x] 实现功能` |
| `#task` | Task tag | `#task` |
| `📅 YYYY-MM-DD` | Due date | `📅 2026-04-15` |
| `⏫` | High priority | `⏫` |
| `🔼` | Medium priority | `🔼` |
| `🔽` | Low priority | `🔽` |
| `✅ YYYY-MM-DD` | Done date | `✅ 2026-04-10` |

### Task Line Format

```
- [ ] {description} #task 📅 {due_date} {priority_emoji}
```

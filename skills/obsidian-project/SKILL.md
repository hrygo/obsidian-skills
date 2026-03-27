---
name: obsidian-project
version: 2.0.0
depends: obsidian-skills-shared
description: |
  Obsidian 项目管理工具 - 创建项目笔记、任务追踪、进度报告、资源关联、项目总结。
  **主动使用场景**：用户说"项目管理"、"创建项目"、"追踪进度"、"项目报告"、"关联资源"、"项目总结"、"归档"时**必须激活**。
---

# Obsidian 项目管理

AI 辅助的项目全生命周期管理。基于 PARA 结构，输出到 `1-Projects/` 目录。

**依赖**: `obsidian-skills-shared` (utils.sh + obsidian-helpers.sh)

---

## 功能总览

| # | 功能 | 触发场景 | 核心脚本 |
|---|------|---------|---------|
| 1 | 创建项目笔记 | "创建项目"、"项目启动" | `create_project_note()` |
| 2 | 任务追踪 | "任务追踪"、"添加任务" | `obsidian_add_task()` (shared) |
| 3 | 进度报告 | "项目报告"、"进度"、"查看进度" | `generate_project_report()` |
| 4 | 资源关联 | "关联资源"、"找相关" | `link_resources()` |
| 5 | 项目总结 | "项目总结"、"归档"、"完成项目" | `update_progress()` + archive |

---

## Step 1: 创建项目笔记

**触发**: 用户说 "创建项目"、"项目启动"、"新项目"

### 步骤

1. 收集信息: 项目名、类型(技术/产品/研究)、目标日期、优先级、描述
2. 调用 `create_project_note()` 生成笔记到 `1-Projects/{slug}.md`
3. 笔记包含: YAML 属性、概述、任务清单(3 phases)、进度查询、里程碑表、时间线

```bash
# 加载脚本
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# 创建项目
note=$(create_project_note "HotPlex Provider 重构" "技术" "2026-04-28" "高" "重构 Provider 接口")
echo "$note" > "1-Projects/hotplex-provider-refactoring.md"
```

### YAML 属性示例

```yaml
---
type: project
status: active
priority: 高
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

### 示例输出

```
✅ 项目笔记已创建: 1-Projects/hotplex-provider-refactoring.md

项目信息:
- 名称: HotPlex Provider 重构
- 类型: 技术
- 优先级: 高 ⏫
- 目标日期: 2026-04-28

初始任务 (9):
Phase 1: 明确目标 | 制定计划 | 分配资源
Phase 2: 核心开发 | 单元测试 | 集成测试
Phase 3: 文档完善 | 代码审查 | 部署上线
```

---

## Step 2: 任务追踪

**触发**: "添加任务"、"完成任务"、"任务列表"

### 步骤

1. 添加任务: 调用 `obsidian_add_task "$project" "$desc" "$due" "$priority"`
2. 完成任务: 替换 `- [ ]` 为 `- [x]`，追加完成日期
3. 列表查看: 调用 `obsidian_get_tasks "$project" "$status"`

```bash
# 添加任务
obsidian_add_task "1-Projects/hotplex-provider" "实现 Provider 接口" "2026-04-05" "高"
# 输出: - [ ] 实现 Provider 接口 #task 📅 2026-04-05 ⏫

# 查看待办
obsidian_get_tasks "1-Projects/hotplex-provider" "incomplete"

# 查看已完成
obsidian_get_tasks "1-Projects/hotplex-provider" "completed"
```

### 任务语法 (Tasks Plugin)

| 元素 | 语法 | 说明 |
|------|------|------|
| 待办 | `- [ ] 描述 #task` | 基本格式 |
| 截止 | `📅 YYYY-MM-DD` | Due date |
| 高优 | `⏫` | High |
| 中优 | `🔼` | Medium |
| 低优 | `🔽` | Low |

### 示例输出

```
✅ 任务已添加: 实现 Provider 接口
📅 截止: 2026-04-05 | 优先级: 高 ⏫
```

---

## Step 3: 进度报告

**触发**: "项目报告"、"进度"、"查看进度"

### 步骤

1. 调用 `generate_project_report "$project"` 生成结构化报告
2. 报告包含: 总览表格、待办列表(Dataview)、已完成列表(Dataview)
3. 附加: 风险评估(颜色编码)、速度计算

```bash
generate_project_report "hotplex-provider-refactoring"
```

### 示例输出

```
📊 项目报告: hotplex-provider-refactoring
生成: 2026-03-28

| 指标     | 数值 | 状态 |
|---------|------|------|
| 总任务   | 10   | -    |
| 已完成   | 3    | -    |
| 完成率   | 30%  | 🟡   |
| 剩余天数 | 23   | 🟢   |
| 已过天数 | 5    | -    |
```

---

## Step 4: 资源关联

**触发**: "关联资源"、"找相关"、"相关笔记"

### 步骤

1. 基于项目名称和关键词搜索 Vault
2. 排除自身，去重已有链接
3. 将推荐资源以 `[[]]` 格式追加到项目笔记

```bash
link_resources "hotplex-provider-refactoring" "provider interface adapter"
```

### 示例输出

```
Searching vault for related resources...
Linked 4 resources to hotplex-provider-refactoring
- [[Provider-Interface-Design]]
- [[Adapter-Pattern-Notes]]
- [[Go-Interface-Best-Practices]]
- [[CLI-Architecture]]
```

---

## Step 5: 项目总结与归档

**触发**: "项目总结"、"完成项目"、"归档"

### 步骤

1. 更新状态: `update_progress "$project" "completed" "项目完成"`
2. 移动到 `4-Archives/Projects/{year}/`
3. 生成总结笔记 (统计、关键成果、经验教训)

```bash
# 更新状态
update_progress "hotplex-provider" "completed" "所有任务已完成"

# 生成总结 (基于 references/project-templates.md 中的 Archive Template)
```

### 示例输出

```
✅ 项目已归档: 4-Archives/Projects/2026/hotplex-provider.md

📊 统计:
- 总任务: 10
- 项目周期: 30 天
- 完成日期: 2026-04-26

📝 总结已生成: 4-Archives/Projects/2026/hotplex-provider-总结.md
```

---

## 文件结构

```
obsidian-project/
├── SKILL.md                          # 本文件 (使用指南)
├── scripts/
│   └── project-manager.sh            # 核心函数
└── references/
    └── project-templates.md          # 模板参考 (项目启动/进度报告/总结)
```

## 共享库依赖

| 来源 | 模块 | 使用的函数 |
|------|------|-----------|
| `obsidian-skills-shared/scripts/common/utils.sh` | 字符串/日期 | `slugify()`, `date_today()`, `timestamp_now()`, `days_between()` |
| `obsidian-skills-shared/scripts/common/obsidian-helpers.sh` | Obsidian 操作 | `obsidian_add_task()`, `obsidian_get_tasks()`, `obsidian_set_property()`, `obsidian_get_property()`, `obsidian_append_to_note()`, `obsidian_search()` |

## 参考

- 详细模板: [references/project-templates.md](references/project-templates.md)
- YAML 最佳实践: `obsidian-skills-shared/references/common/yaml-best-practices.md`
- PARA 方法: `obsidian-skills-shared/references/common/para-zettelkasten-method.md`
- Obsidian Tasks 插件: https://publish.obsidian.md/tasks/

---

**版本**: 2.0.0 (2026-03-28) | **依赖**: obsidian-skills-shared

---
name: obsidian-maintain
version: 2.0.0
depends: obsidian-skills-shared
description: Obsidian 定期维护工具。自动清理 Inbox、归档项目、检测断裂链接、生成健康报告。**主动使用场景**：用户说"维护"、"清理"、"归档"、"整理"、"检查"、"Inbox"、"断链"、"健康报告"时**必须激活**。
---

# Obsidian 定期维护

自动化 Obsidian 知识库的定期维护任务。当用户提到维护、清理、归档、整理、检查时主动触发。

## 支持的维护任务

| # | 任务 | 命令 | 说明 |
|---|------|------|------|
| 1 | Inbox 清理 | `maintenance.sh inbox [DAYS]` | 扫描 0-Inbox 中超过 N 天的笔记，分类并建议移动 |
| 2 | 项目归档 | `maintenance.sh archive [DAYS]` | 检测已完成项目（status 或任务完成率），归档到 4-Archives/ |
| 3 | 断裂链接 | `maintenance.sh links` | 全库扫描断裂的 wikilinks，报告不存在目标的链接 |
| 4 | 健康报告 | `maintenance.sh health` | 生成知识库健康报告（评分、指标、建议行动） |
| 5 | 定期执行 | `maintenance.sh weekly\|monthly` | 组合执行所有任务 |

---

## 脚本入口

```bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# Run specific task
bash scripts/maintenance.sh inbox 7        # Clean inbox (7-day threshold)
bash scripts/maintenance.sh archive 30     # Archive projects (30-day threshold)
bash scripts/maintenance.sh links          # Detect broken links
bash scripts/maintenance.sh health         # Generate health report

# Composite workflows
bash scripts/maintenance.sh weekly         # All tasks, weekly thresholds
bash scripts/maintenance.sh monthly        # All tasks, monthly (deeper) thresholds
```

---

## 任务 1: Inbox 清理

**触发词**: 清理 Inbox、整理收件箱、处理旧笔记

### 步骤

1. 扫描 `0-Inbox` 目录，找出超过指定天数的笔记（默认 7 天）
2. 跳过带有排除标签（`#重要`、`#保留`）的笔记
3. 按内容特征分类每个笔记（project / knowledge / resource / trash）
4. 展示分类建议表，确认后执行移动或删除

### 分类规则

```
tags 含 "project/项目"           -> project   -> 1-Projects/
内容含 "TODO/任务/deadline/截止"  -> project   -> 1-Projects/
内容含 "学习/研究/笔记/note"      -> knowledge -> Zettelkasten/Fleeting-Notes/
内容含 "资源/参考/链接/URL"       -> resource  -> 3-Resources/
内容含 "临时/temp/测试"           -> trash     -> DELETE
其他                              -> unknown   -> 4-Archives/
```

### 示例输出

```
Scanning 0-Inbox (>7 days)...

Inbox: 12 notes (7 old, 5 recent)

Note                                     Age   Type        Target
----                                     ---   ----        ------
灵感-AI-图谱                             10d   knowledge   Zettelkasten/Fleeting-Notes/
项目-重构计划                            15d   project     1-Projects/
学习笔记-React                           12d   resource    3-Resources/
测试文件-临时                            8d    trash       DELETE

Execute suggested cleanup? [y/N]: y
  Moved: 灵感-AI-图谱 -> Zettelkasten/Fleeting-Notes/
  Moved: 项目-重构计划 -> 1-Projects/
  Moved: 学习笔记-React -> 3-Resources/
  Deleted: 测试文件-临时
Inbox cleanup done.
```

---

## 任务 2: 项目归档

**触发词**: 归档项目、整理已完成项目、项目清理

### 步骤

1. 扫描 `1-Projects` 目录
2. 检测 `status: completed` 或 `status: done` 且完成日期超过指定天数（默认 30 天）的项目
3. 备选：任务完成率 100% 的项目
4. 确认后移动到 `4-Archives/YYYY/<project-name>`，更新 `archived_date` 和 `status` 属性

### 示例输出

```
Scanning completed projects (completed >30d or 100% tasks)...

| HotPlex-v0.35 | 2026-02-15 | 41d |
| NoteApp-v2    | 100% done  | 12 tasks |

Archive these projects? [y/N]: y
  Archived: HotPlex-v0.35 -> 4-Archives/2026/HotPlex-v0.35
  Archived: NoteApp-v2 -> 4-Archives/2026/NoteApp-v2
Project archival done.
```

---

## 任务 3: 断裂链接检测

**触发词**: 检查链接、断裂链接、链接检测

### 步骤

1. 遍历全库笔记（排除 `Templates/`、`Configs/`、`.trash/`）
2. 提取每个笔记中的 wikilinks（去除锚点和显示文本）
3. 检查每个链接目标是否存在
4. 报告断裂链接列表

### 示例输出

```
Scanning vault for broken links...

| 项目总结.md | [[已删除的笔记]] | not found |
| 技术栈.md   | [[旧文档]]       | not found |
| 周报-W12.md | [[会议纪要-0315]] | not found |

Scan complete: 234 notes, 567 links, 3 broken
```

**修复建议**：对每个断裂链接，搜索相似笔记，提供替换/删除/创建占位笔记选项。

---

## 任务 4: 健康报告

**触发词**: 健康报告、知识库检查、维护报告

### 步骤

1. 收集全库指标：笔记数、连接数、孤岛数、断裂链接、未分类笔记
2. 计算健康评分（满分 100）
3. 生成报告到 `Configs/Reports/health-report-YYYY-MM-DD.md`

### 健康评分算法

| 因子 | 扣分 | 上限 |
|------|------|------|
| 平均连接度 < 2 | -10/单位 | -30 |
| 知识孤岛 | -2/个 | -30 |
| 断裂链接 | -3/个 | -20 |
| 未分类笔记 | -0.5/个 | -20 |

### 示例输出

```
Generating health report...
Report saved: Configs/Reports/health-report-2026-03-28.md (87/100)
```

**报告内容**:

```
## Overview

| Metric            | Value | Status |
|-------------------|-------|--------|
| Total Notes       | 234   | -      |
| Avg Connectivity  | 2.4   | OK     |
| Island Notes      | 12    | WARN   |
| Broken Links      | 3     | OK     |
| Untagged Notes    | 8     | OK     |

## Health Score: 87/100

## Suggested Actions
### High Priority
- Fix 3 broken links
- Connect 12 island notes
### Medium Priority
- Tag 8 untagged notes
```

---

## 任务 5: 定期执行

**触发词**: 每周维护、每月维护、执行维护

### Weekly (周日 20:00)

1. Inbox 清理（7 天阈值）
2. 项目归档（30 天阈值）
3. 断裂链接检测
4. 健康报告

### Monthly (1 号 10:00)

1. 深度 Inbox 清理（30 天阈值）
2. 深度项目归档（90 天阈值）
3. 全量链接扫描
4. 健康报告 + 趋势对比
5. 建议执行完整备份

---

## 配置

通过环境变量覆盖默认值：

| 变量 | 默认值 | 说明 |
|------|--------|------|
| `INBOX_CLEANUP_DAYS` | `7` | Inbox 清理天数阈值 |
| `INBOX_EXCLUDE_TAGS` | `重要,保留` | 不自动移动的标签 |
| `PROJECT_ARCHIVE_DAYS` | `30` | 项目归档天数阈值 |
| `LINK_SIMILARITY_THRESHOLD` | `70` | 链接修复相似度阈值 |
| `REPORT_OUTPUT_PATH` | `Configs/Reports/` | 报告输出目录 |
| `EXCLUDE_PATHS` | `Templates/,Configs/,.trash/` | 扫描排除路径 |

---

## 性能优化

大型知识库（>1000 笔记）建议：

- **增量链接检查**：只扫描最近修改的笔记，维护时间戳文件
- **定时错峰**：将全量扫描安排在非工作时间
- **并行处理**：对独立笔记的链接检查可并行执行（`parallel -j 4`）

---

## 相关文件

| 文件 | 说明 |
|------|------|
| `scripts/maintenance.sh` | 核心维护脚本（所有任务实现） |
| `references/maintenance-checklist.md` | 维护检查清单和最佳实践 |
| `../obsidian-skills-shared/scripts/common/utils.sh` | 共享工具函数 |
| `../obsidian-skills-shared/scripts/common/obsidian-helpers.sh` | Obsidian CLI 封装 |

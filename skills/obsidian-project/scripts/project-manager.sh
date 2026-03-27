#!/bin/bash
# Project management core functions for Obsidian
# Version: 2.0.0 (2026-03-28)
# Depends: obsidian-skills-shared

# Resolve shared library path
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# ==============================================================================
# Project Note Creation
# ==============================================================================

# Create a full project note from parameters
# Usage: create_project_note "项目名" "技术|产品|研究" "2026-04-28" "高|中|低" "描述"
create_project_note() {
    local project_name="$1"
    local project_type="${2:-技术}"
    local target_date="$3"
    local priority="${4:-中}"
    local description="$5"

    # Defaults
    [ -z "$target_date" ] && target_date=$(date -j -v+30d +"%Y-%m-%d" 2>/dev/null || date -d "+30 days" +%Y-%m-%d)
    [ -z "$description" ] && description="待补充"

    local slug_name
    slug_name=$(slugify "$project_name")
    local today
    today=$(date_today)
    local now
    now=$(timestamp_now)

    # Phase dates (relative)
    local phase1_start="$today"
    local phase1_end=$(date -j -v+7d +"%Y-%m-%d" 2>/dev/null || date -d "+7 days" +%Y-%m-%d)
    local phase2_start="$phase1_end"
    local phase2_end=$(date -j -v+21d +"%Y-%m-%d" 2>/dev/null || date -d "+21 days" +%Y-%m-%d)
    local phase3_start="$phase2_end"

    # Priority emoji
    local priority_emoji
    case $priority in
        高) priority_emoji="⏫" ;;
        中) priority_emoji="🔼" ;;
        低) priority_emoji="🔽" ;;
        *) priority_emoji="🔼" ;;
    esac

    # Build note content
    cat <<NOTEEOF
---
type: project
status: active
priority: ${priority}
created: ${now}
start_date: ${today}
target_date: ${target_date}
tags:
  - project
  - ${project_type}
  - active
related_areas:
  - "[[责任领域]]"
---

# 项目: ${project_name}

> 创建: ${today} | 状态: active | 优先级: ${priority_emoji}

## 概述

### 背景
[为什么启动这个项目?]

### 目标
${description}

### 范围
- **包含**: [待定义]
- **不包含**: [待定义]

## 任务清单

### Phase 1: 规划
- [ ] 明确项目目标 #task 📅 ${phase1_end} ⏫
- [ ] 制定详细计划 #task 📅 ${phase1_end}
- [ ] 分配资源 #task 📅 ${phase1_end}

### Phase 2: 执行
- [ ] 核心功能开发 #task 📅 ${phase2_end} ⏫
- [ ] 单元测试 #task 📅 ${phase2_end}
- [ ] 集成测试 #task 📅 ${phase2_end}

### Phase 3: 收尾
- [ ] 文档完善 #task 📅 ${target_date}
- [ ] 代码审查 #task 📅 ${target_date}
- [ ] 部署上线 #task 📅 ${target_date} ⏫

## 进度追踪

\`\`\`dataview
TASK FROM "1-Projects/${slug_name}"
WHERE !completed
SORT priority DESC, due DESC
\`\`\`

### 完成率
\`\`\`dataview
TABLE
  length(filter(file.tasks, (t) => t.completed)) as "已完成",
  length(file.tasks) as "总任务",
  round(length(filter(file.tasks, (t) => t.completed)) / length(file.tasks) * 100) + "%" as "进度"
FROM "1-Projects/${slug_name}"
\`\`\`

## 里程碑

| 里程碑 | 目标日期 | 状态 | 完成度 |
|--------|---------|------|--------|
| M1: 启动完成 | ${phase1_end} | 🟡 进行中 | 0% |
| M2: 核心完成 | ${phase2_end} | ⚪ 未开始 | 0% |
| M3: 上线 | ${target_date} | ⚪ 未开始 | 0% |

## 相关资源

- [[技术文档模板]]
- [[参考资料]]

## 时间线

\`\`\`mermaid
gantt
    title ${project_name} 时间线
    dateFormat  YYYY-MM-DD
    section 规划
    明确目标           :a1, ${today}, 3d
    制定计划           :a2, after a1, 4d
    section 执行
    核心开发           :b1, after a2, 10d
    测试               :b2, after b1, 4d
    section 收尾
    文档完善           :c1, after b2, 3d
    部署上线           :c2, after c1, 3d
\`\`\`

## 更新日志

### ${today}
- 项目创建
- 初始任务清单

---

#project/${slug_name} #active
NOTEEOF
}

# ==============================================================================
# Progress Management
# ==============================================================================

# Update progress of a project note
# Usage: update_progress "project-slug" "completed|blocked|notes..."
update_progress() {
    local project="$1"
    local status="${2:-update}"
    local note="$3"
    local today
    today=$(date_today)

    # Update frontmatter status if specified
    case $status in
        completed)
            obsidian_set_property "$project" "status" "completed"
            obsidian_set_property "$project" "completed_date" "$today"
            ;;
        blocked)
            obsidian_set_property "$project" "status" "blocked"
            ;;
    esac

    # Append update to changelog
    local entry="\n### ${today}\n${note:-- 进度更新}"
    obsidian_append_to_note "$project" "$entry"

    echo "Progress updated: $project ($status)"
}

# Generate a project progress report
# Usage: generate_project_report "project-slug"
generate_project_report() {
    local project="$1"

    # Gather stats
    local target_date
    target_date=$(obsidian_get_property "$project" "target_date")
    local start_date
    start_date=$(obsidian_get_property "$project" "start_date")
    local today
    today=$(date_today)

    # Calculate days
    local days_remaining=0
    local days_elapsed=0
    if [ -n "$target_date" ]; then
        days_remaining=$(days_between "$today" "$target_date")
    fi
    if [ -n "$start_date" ]; then
        days_elapsed=$(days_between "$start_date" "$today")
    fi

    # Task stats
    local total_tasks
    total_tasks=$(obsidian_get_tasks "$project" "all" | wc -l | tr -d ' ')
    local completed_tasks
    completed_tasks=$(obsidian_get_tasks "$project" "completed" | wc -l | tr -d ' ')
    local completion_rate=0
    if [ "$total_tasks" -gt 0 ]; then
        completion_rate=$((completed_tasks * 100 / total_tasks))
    fi

    # Build report
    cat <<REPORTEOF
📊 项目报告: ${project}
生成: ${today}

## 总览
| 指标 | 数值 | 状态 |
|------|------|------|
| 总任务 | ${total_tasks} | - |
| 已完成 | ${completed_tasks} | - |
| 完成率 | ${completion_rate}% | $( [ $completion_rate -ge 80 ] && echo "🟢" || ([ $completion_rate -ge 40 ] && echo "🟡" || echo "🔴")) |
| 剩余天数 | ${days_remaining} | $( [ $days_remaining -gt 14 ] && echo "🟢" || ([ $days_remaining -gt 7 ] && echo "🟡" || echo "🔴")) |
| 已过天数 | ${days_elapsed} | - |

## 待办 (Dataview)
\`\`\`dataview
TASK FROM "1-Projects/${project}"
WHERE !completed
SORT priority DESC, due ASC
\`\`\`

## 已完成 (Dataview)
\`\`\`dataview
TASK FROM "1-Projects/${project}"
WHERE completed
SORT completed DESC
\`\`\`
REPORTEOF
}

# ==============================================================================
# Resource Linking
# ==============================================================================

# Auto-suggest and link related resources to a project
# Usage: link_resources "project-slug" ["extra-keywords"]
link_resources() {
    local project="$1"
    local extra_keywords="${2:-}"
    local project_name
    project_name=$(obsidian_get_property "$project" "tags" 2>/dev/null | head -1)

    # Extract keywords from project name + extras
    local search_terms="${project_name} ${extra_keywords}"

    echo "Searching vault for related resources..."

    # Search for related notes
    local related
    related=$(obsidian_search "$search_terms" 10)

    if [ -z "$related" ]; then
        echo "No related resources found."
        return
    fi

    # Build resource section
    local resource_section="## 推荐关联资源\n"
    local count=0
    while IFS= read -r note; do
        [ -z "$note" ] && continue
        [ "$note" = "$project" ] && continue  # Skip self
        resource_section="${resource_section}- [[${note}]]\n"
        count=$((count + 1))
    done <<< "$related"

    if [ $count -gt 0 ]; then
        obsidian_append_to_note "$project" "\n${resource_section}"
        echo "Linked ${count} resources to ${project}"
    else
        echo "No new resources to link."
    fi
}

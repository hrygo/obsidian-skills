#!/bin/bash
# Obsidian TIL Manager - Today I Learned Note Management
# Version: 2.0.0 (2026-03-27)
# Dependencies: obsidian-skills-shared

set -e

# Load shared utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# ==============================================================================
# TIL Creation
# ==============================================================================

create_til_note() {
    local content="$1"
    local options="${2:-{}}"

    # Parse options
    local language=$(echo "$options" | jq -r '.language // "auto"')
    local category=$(echo "$options" | jq -r '.category // "general"')
    local silent=$(echo "$options" | jq -r '.silent // false')

    # Step 1: Detect language (if auto)
    if [ "$language" = "auto" ]; then
        language=$(detect_language "$content")
    fi

    # Step 2: Extract topic from content
    local topic=$(extract_topic "$content")
    local slug=$(slugify "$topic")

    # Step 3: Generate note name
    local note_name="TIL-$(date +%Y-%m-%d)-$slug"

    # Step 4: Detect category (if not specified)
    if [ "$category" = "general" ]; then
        category=$(infer_category "$content" "$language")
    fi

    # Step 5: Generate full content
    local full_content=$(generate_til_template "$content" "$language" "$topic" "$category")

    # Step 6: Create note
    obsidian_ensure_running || exit 1
    local note_path=$(obsidian_create_note "$note_name" "$full_content" "3-Resources/TIL/" "$silent")

    # Step 7: Set properties
    local tags="til,$language,$category"
    obsidian_set_property "$note_name" "type" "til" "string"
    obsidian_set_property "$note_name" "language" "$language" "string"
    obsidian_set_property "$note_name" "topic" "$topic" "string"
    obsidian_set_property "$note_name" "category" "$category" "string"
    obsidian_set_property "$note_name" "created" "$(timestamp_now)" "date"
    obsidian_set_property "$note_name" "tags" "$tags" "list"

    # Step 8: Recommend related notes (if not silent)
    if [ "$silent" = "false" ]; then
        local related=$(recommend_related_tils "$topic" "$language" 5)
        echo "$note_name|$related"
    else
        echo "$note_name"
    fi
}

# ==============================================================================
# Topic Extraction
# ==============================================================================

extract_topic() {
    local content="$1"

    # Try to extract from first heading
    local heading=$(echo "$content" | grep -m1 '^# ' | sed 's/^# //')

    if [ -n "$heading" ]; then
        echo "$heading"
        return
    fi

    # Fallback: extract from first sentence
    local first_sentence=$(echo "$content" | head -1 | cut -d'.' -f1)
    echo "$first_sentence" | awk '{print $1, $2, $3}'
}

# ==============================================================================
# Language Detection (Extended)
# ==============================================================================

detect_language() {
    local content="$1"

    # Go keywords
    if echo "$content" | grep -qE '\b(func|package|import|goroutine|channel|defer|go)\b'; then
        echo "go"
    # Python keywords
    elif echo "$content" | grep -qE '\b(def|import|from|python|self|__init__|class)\b'; then
        echo "python"
    # TypeScript/JavaScript keywords
    elif echo "$content" | grep -qE '\b(function|const|let|var|=>|async|await|interface|type)\b'; then
        echo "typescript"
    # Rust keywords
    elif echo "$content" | grep -qE '\b(fn|let|mut|pub|struct|impl|use|mod|crate)\b'; then
        echo "rust"
    # SQL keywords
    elif echo "$content" | grep -qE '\b(SELECT|FROM|WHERE|INSERT|UPDATE|DELETE|JOIN)\b'; then
        echo "sql"
    # Shell keywords
    elif echo "$content" | grep -qE '\b(#!/bin/bash|echo|export|source|\$\(|if \[|then|fi)\b'; then
        echo "bash"
    # Default
    else
        echo "text"
    fi
}

# ==============================================================================
# Category Inference
# ==============================================================================

infer_category() {
    local content="$1"
    local language="$2"

    # Language-based categories
    case $language in
        go) echo "backend" ;;
        python) echo "data-science" ;;
        typescript|javascript) echo "frontend" ;;
        rust) echo "systems" ;;
        sql) echo "database" ;;
        bash) echo "devops" ;;
        *)
            # Content-based inference
            if echo "$content" | grep -qiE "性能|performance|优化|optimize"; then
                echo "performance"
            elif echo "$content" | grep -qiE "测试|test|testing"; then
                echo "testing"
            elif echo "$content" | grep -qiE "安全|security|auth"; then
                echo "security"
            elif echo "$content" | grep -qiE "并发|concurrent|async"; then
                echo "concurrency"
            else
                echo "general"
            fi
            ;;
    esac
}

# ==============================================================================
# TIL Template Generation
# ==============================================================================

generate_til_template() {
    local content="$1"
    local language="$2"
    local topic="$3"
    local category="$4"

    # Extract code blocks (if any)
    local code_section=""
    if echo "$content" | grep -q '```'; then
        code_section=$(echo "$content" | sed -n '/```/,/```/p')
    else
        # Try to detect and wrap code
        if [ "$language" != "text" ]; then
            # Assume entire content is code
            code_section="\`\`\`$language\n$content\n\`\`\`"
        fi
    fi

    # Extract non-code content
    local description="$content"
    if [ -n "$code_section" ]; then
        description=$(echo "$content" | grep -v '```' | head -5)
    fi

    cat <<EOF
---
type: til
created: $(timestamp_now)
language: $language
topic: $topic
category: $category
tags:
  - til
  - $language
  - $category
level: intermediate
source: manual
---

# Today I Learned: $topic

## 概述
$description

## 代码示例

$code_section

## 关键点

1. **[核心概念]**
   - [要点说明]

2. **[适用场景]**
   - [场景描述]

3. **[注意事项]**
   - [潜在陷阱]

## 相关资源

- [[相关笔记 1]]
- [[相关笔记 2]]

## 参考链接

- [官方文档](https://example.com)

---
#til #$language #$category
EOF
}

# ==============================================================================
# Related TIL Recommendation
# ==============================================================================

recommend_related_tils() {
    local topic="$1"
    local language="$2"
    local limit="${3:-5}"

    local related=""

    # Search by language
    if [ "$language" != "text" ]; then
        related+=$(obsidian_search "tag:#til AND language:$language" 3)
    fi

    # Search by topic keywords
    local keywords=$(extract_keywords "$topic" 3)
    for keyword in ${keywords//,/ }; do
        related+=$(obsidian_search "tag:#til AND $keyword" 2)
    done

    # Deduplicate and limit
    echo "$related" | tr ' ' '\n' | grep -v '^$' | sort -u | head -n "$limit" | tr '\n' ',' | sed 's/,$//'
}

# ==============================================================================
# TIL Statistics
# ==============================================================================

generate_til_stats() {
    local period="${1:-month}"  # week, month, year, all

    local total=$(obsidian_search "type:til" 1000 | wc -l)

    # By language
    local go_count=$(obsidian_search "type:til AND language:go" 1000 | wc -l)
    local ts_count=$(obsidian_search "type:til AND language:typescript" 1000 | wc -l)
    local python_count=$(obsidian_search "type:til AND language:python" 1000 | wc -l)

    # By category
    local backend_count=$(obsidian_search "type:til AND category:backend" 1000 | wc -l)
    local frontend_count=$(obsidian_search "type:til AND category:frontend" 1000 | wc -l)
    local devops_count=$(obsidian_search "type:til AND category:devops" 1000 | wc -l)

    # Period filter
    local date_filter=""
    case $period in
        week) date_filter="created:$(date -d '-7 days' +%Y-%m-%d)" ;;
        month) date_filter="created:$(date -d '-30 days' +%Y-%m-%d)" ;;
        year) date_filter="created:$(date -d '-365 days' +%Y-%m-%d)" ;;
    esac

    local period_count=0
    if [ -n "$date_filter" ]; then
        period_count=$(obsidian_search "type:til AND $date_filter" 1000 | wc -l)
    else
        period_count=$total
    fi

    cat <<EOF
{
  "period": "$period",
  "total": $total,
  "period_count": $period_count,
  "by_language": {
    "go": $go_count,
    "typescript": $ts_count,
    "python": $python_count
  },
  "by_category": {
    "backend": $backend_count,
    "frontend": $frontend_count,
    "devops": $devops_count
  }
}
EOF
}

# ==============================================================================
# TIL Index Generation
# ==============================================================================

generate_til_index() {
    local group_by="${1:-language}"  # language, category, date

    cat > "3-Resources/TIL/TIL-索引.md" <<EOF
---
type: til-index
created: $(timestamp_now)
tags:
  - til
  - index
---

# TIL 索引

生成时间: $(date "+%Y-%m-%d %H:%M:%S")

## 统计

$(generate_til_stats month | jq -r '"- 本月新增: \(.period_count) 个\n- 总计: \(.total) 个"')

## 按语言分组

EOF

    # Group by language
    for lang in go typescript python rust bash sql; do
        local count=$(obsidian_search "type:til AND language:$lang" 1000 | wc -l)

        if [ $count -gt 0 ]; then
            cat >> "3-Resources/TIL/TIL-索引.md" <<EOF

### $lang ($count)

\`\`\`dataview
TABLE
  topic as "主题",
  created as "日期",
  category as "分类"
FROM "3-Resources/TIL"
WHERE language = "$lang"
SORT created DESC
\`\`\`

EOF
        fi
    done

    echo "✅ TIL 索引已生成"
}

# ==============================================================================
# CLI Entry Point
# ==============================================================================

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    case "${1:-}" in
        create)
            shift
            create_til_note "$@"
            ;;
        stats)
            shift
            generate_til_stats "$@"
            ;;
        index)
            shift
            generate_til_index "$@"
            ;;
        detect-language)
            shift
            detect_language "$@"
            ;;
        *)
            echo "Usage: $0 {create|stats|index|detect-language} ..."
            exit 1
            ;;
    esac
fi

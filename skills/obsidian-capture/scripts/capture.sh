#!/bin/bash
# Obsidian Capture - Core capture logic
# Version: 2.0.0 (2026-03-27)
# Dependencies: obsidian-skills-shared

set -e

# Load shared utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# ==============================================================================
# Main Capture Function
# ==============================================================================

obsidian_quick_capture() {
    local content="$1"
    local options="${2:-{}}"

    # Parse options
    local auto_tags=$(echo "$options" | jq -r '.auto_tags // true')
    local auto_related=$(echo "$options" | jq -r '.auto_related // true')
    local suggest_path=$(echo "$options" | jq -r '.suggest_path // true')
    local silent=$(echo "$options" | jq -r '.silent // false')

    # Step 1: Analyze content
    local analysis=$(analyze_content "$content")
    local keywords=$(echo "$analysis" | jq -r '.keywords[]')
    local note_type=$(echo "$analysis" | jq -r '.type')
    local content_language=$(echo "$analysis" | jq -r '.language')

    # Step 2: Create note
    local note_name="灵感-$(date +%Y%m%d-%H%M)"
    local note_path=$(obsidian_create_note "$note_name" "$content" "0-Inbox/" "$silent")

    # Step 3: Set properties
    obsidian_set_property "$note_name" "created" "$(timestamp_now)" "date"
    obsidian_set_property "$note_name" "type" "fleeting-note" "string"

    # Step 4: Generate recommendations (if not silent)
    if [ "$silent" = "false" ]; then
        local recommendations="{}"

        if [ "$auto_tags" = "true" ]; then
            local tags=$(recommend_tags "$content" "$keywords")
            recommendations=$(echo "$recommendations" | jq --arg tags "$tags" '. + {tags: $tags}')
        fi

        if [ "$auto_related" = "true" ]; then
            local related=$(find_related_notes "$content" "$keywords" 5)
            recommendations=$(echo "$recommendations" | jq --arg related "$related" '. + {related: $related}')
        fi

        if [ "$suggest_path" = "true" ]; then
            local path=$(suggest_para_location "$note_type")
            recommendations=$(echo "$recommendations" | jq --arg path "$path" '. + {path: $path}')
        fi

        echo "$recommendations" | jq '.'
    fi

    echo "$note_name"
}

# ==============================================================================
# Content Analysis
# ==============================================================================

analyze_content() {
    local content="$1"

    # Extract keywords
    local keywords=$(extract_keywords "$content" 5 | tr '\n' ',' | sed 's/,$//')

    # Detect content type
    local note_type="unknown"
    if echo "$content" | grep -qiE "项目|project|任务|task|TODO"; then
        note_type="project"
    elif echo "$content" | grep -qiE "学习|研究|笔记|note|learn"; then
        note_type="knowledge"
    elif echo "$content" | grep -qiE "资源|参考|链接|URL|resource"; then
        note_type="resource"
    elif echo "$content" | grep -qiE "会议|meeting|讨论|discuss"; then
        note_type="meeting"
    fi

    # Detect language
    local language=$(detect_language "$content")

    # Return JSON
    cat <<EOF
{
  "keywords": "$(echo "$keywords" | jq -R 'split(",")')",
  "type": "$note_type",
  "language": "$language"
}
EOF
}

# ==============================================================================
# Tag Recommendation
# ==============================================================================

recommend_tags() {
    local content="$1"
    local keywords="$2"

    # Get historical tags (cached)
    local cache_file="/tmp/obsidian-tags-cache.txt"
    if [ ! -f "$cache_file" ] || [ $(file_age_days "$cache_file") -gt 1 ]; then
        obsidian_get_all_tags 100 > "$cache_file"
    fi
    local historical_tags=$(cat "$cache_file")

    # Match keywords to tags
    local recommended_tags=""
    for keyword in ${keywords//,/ }; do
        # Find matching tag (case-insensitive)
        local matching_tag=$(echo "$historical_tags" | grep -i "$keyword" | head -1)
        if [ -n "$matching_tag" ]; then
            recommended_tags="$recommended_tags,$matching_tag"
        fi
    done

    # Add default tags based on content type
    local note_type=$(analyze_content "$content" | jq -r '.type')
    case $note_type in
        project) recommended_tags="$recommended_tags,待处理" ;;
        knowledge) recommended_tags="$recommended_tags,灵感" ;;
        resource) recommended_tags="$recommended_tags,资源" ;;
        meeting) recommended_tags="$recommended_tags,会议" ;;
    esac

    # Deduplicate and format
    echo "$recommended_tags" | tr ',' '\n' | grep -v '^$' | sort -u | tr '\n' ',' | sed 's/^,//;s/,$//'
}

# ==============================================================================
# Related Notes
# ==============================================================================

find_related_notes() {
    local content="$1"
    local keywords="$2"
    local limit="${3:-5}"

    local related=""
    for keyword in ${keywords//,/ }; do
        local matches=$(obsidian_search "$keyword" 3)
        related="$related\n$matches"
    done

    # Deduplicate and limit
    echo -e "$related" | grep -v '^$' | sort -u | head -n "$limit" | tr '\n' ',' | sed 's/,$//'
}

# ==============================================================================
# PARA Location Suggestion
# ==============================================================================

suggest_para_location() {
    local note_type="$1"

    case $note_type in
        project) echo "1-Projects/" ;;
        knowledge) echo "Zettelkasten/Fleeting-Notes/" ;;
        resource) echo "3-Resources/" ;;
        meeting) echo "1-Projects/Meetings/" ;;
        *) echo "0-Inbox/" ;;
    esac
}

# ==============================================================================
# Enhanced Content Detection
# ==============================================================================

# Detect and enhance URLs
enhance_urls() {
    local content="$1"

    if echo "$content" | grep -qE 'https?://'; then
        local urls=$(echo "$content" | grep -oE 'https?://[^ ]+')

        for url in $urls; do
            # Extract metadata (simplified - in production use curl + jq)
            local title="Web Resource"
            local description=""

            # Add to content
            content="$content\n\n## 来源\n- URL: $url\n- 标题: $title\n- 描述: $description"
        done
    fi

    echo "$content"
}

# Detect and format code blocks
enhance_code() {
    local content="$1"

    # If content looks like code but has no fence
    if ! echo "$content" | grep -q '```'; then
        local language=$(detect_language "$content")

        if [ "$language" != "text" ]; then
            content="\`\`\`$language\n$content\n\`\`\`"
        fi
    fi

    echo "$content"
}

# Detect and format tasks
enhance_tasks() {
    local content="$1"

    # Convert TODO markers to Tasks plugin format
    if echo "$content" | grep -qiE 'TODO|待办|任务'; then
        # Add task tag
        content="$content #task 📅 $(date +%Y-%m-%d)"
    fi

    echo "$content"
}

# ==============================================================================
# CLI Entry Point
# ==============================================================================

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    case "${1:-}" in
        capture)
            shift
            obsidian_quick_capture "$@"
            ;;
        analyze)
            shift
            analyze_content "$@"
            ;;
        recommend-tags)
            shift
            recommend_tags "$@"
            ;;
        *)
            echo "Usage: $0 {capture|analyze|recommend-tags} ..."
            exit 1
            ;;
    esac
fi

#!/bin/bash
# Obsidian Vault Maintenance Scripts
# Version: 2.0.0 (2026-03-28)
# Depends: obsidian-skills-shared (utils.sh, obsidian-helpers.sh)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# ==============================================================================
# Configuration (override via environment or config file)
# ==============================================================================

INBOX_CLEANUP_DAYS="${INBOX_CLEANUP_DAYS:-7}"
INBOX_EXCLUDE_TAGS="${INBOX_EXCLUDE_TAGS:-重要,保留}"
PROJECT_ARCHIVE_DAYS="${PROJECT_ARCHIVE_DAYS:-30}"
LINK_SIMILARITY_THRESHOLD="${LINK_SIMILARITY_THRESHOLD:-70}"
REPORT_OUTPUT_PATH="${REPORT_OUTPUT_PATH:-Configs/Reports/}"
EXCLUDE_PATHS="${EXCLUDE_PATHS:-Templates/,Configs/,.trash/}"

# ==============================================================================
# Task 1: Inbox Cleanup
# ==============================================================================

# Classify a note into categories based on content and tags
classify_note() {
    local note="$1"
    local content
    content=$(obsidian_read_note "$note")
    local tags
    tags=$(obsidian_get_note_tags "$note")

    # Rule 1: Check tags for project indicators
    if echo "$tags" | grep -qi "project\|项目"; then
        echo "project"
        return
    fi

    # Rule 2: Check content keywords
    if echo "$content" | grep -qE "TODO|任务|deadline|截止"; then
        echo "project"
    elif echo "$content" | grep -qE "学习|研究|笔记|note"; then
        echo "knowledge"
    elif echo "$content" | grep -qE "资源|参考|链接|URL"; then
        echo "resource"
    elif echo "$content" | grep -qE "临时|temp|测试"; then
        echo "trash"
    else
        echo "unknown"
    fi
}

# Get suggested target path based on note classification
get_target_path() {
    local note_type="$1"
    case "$note_type" in
        project)  echo "1-Projects/" ;;
        knowledge) echo "Zettelkasten/Fleeting-Notes/" ;;
        resource) echo "3-Resources/" ;;
        trash)    echo "DELETE" ;;
        *)        echo "4-Archives/" ;;
    esac
}

# Scan old inbox notes and generate cleanup suggestions
# Usage: inbox_cleanup [days]
inbox_cleanup() {
    local days="${1:-$INBOX_CLEANUP_DAYS}"
    local today
    today=$(date_today)
    local old_notes=()
    local kept=0

    obsidian_ensure_running || return 1

    echo "Scanning 0-Inbox (>${days} days)..."

    for note in $(obsidian_list_notes "0-Inbox"); do
        # Check exclude tags
        local tags
        tags=$(obsidian_get_note_tags "$note")
        local skip=false
        for ex_tag in $(echo "$INBOX_EXCLUDE_TAGS" | tr ',' ' '); do
            if echo "$tags" | grep -q "$ex_tag"; then
                skip=true
                break
            fi
        done
        if [ "$skip" = true ]; then
            ((kept++))
            continue
        fi

        # Check note age
        local age
        age=$(file_age_days "$note")
        if [ "$age" -gt "$days" ]; then
            local note_type
            note_type=$(classify_note "$note")
            local target
            target=$(get_target_path "$note_type")
            old_notes+=("| $note | ${age}d | $note_type | $target |")
        else
            ((kept++))
        fi
    done

    # Report
    local total=$(( ${#old_notes[@]} + kept ))
    echo ""
    echo "Inbox: $total notes (${#old_notes[@]} old, $kept recent)"

    if [ ${#old_notes[@]} -eq 0 ]; then
        echo "No cleanup needed."
        return 0
    fi

    echo ""
    printf "%-40s %5s %-12s %s\n" "Note" "Age" "Type" "Target"
    printf "%-40s %5s %-12s %s\n" "----" "---" "----" "------"
    for entry in "${old_notes[@]}"; do
        echo "$entry"
    done

    # Execute
    if confirm "Execute suggested cleanup?"; then
        for entry in "${old_notes[@]}"; do
            local note target
            note=$(echo "$entry" | awk -F'|' '{gsub(/^ +| +$/, "", $2); print $2}')
            target=$(echo "$entry" | awk -F'|' '{gsub(/^ +| +$/, "", $5); print $5}')

            if [ "$target" = "DELETE" ]; then
                obsidian_delete_note "$note"
                echo "  Deleted: $note"
            else
                obsidian_move_note "$note" "$target"
                echo "  Moved: $note -> $target"
            fi
        done
        echo "Inbox cleanup done."
    else
        echo "Skipped."
    fi
}

# ==============================================================================
# Task 2: Project Archival
# ==============================================================================

# Detect and archive completed projects
# Usage: auto_archive_projects [archive_days]
auto_archive_projects() {
    local archive_days="${1:-$PROJECT_ARCHIVE_DAYS}"
    local candidates=()

    obsidian_ensure_running || return 1

    echo "Scanning completed projects (completed >${archive_days}d or 100% tasks)..."

    for project in $(obsidian_list_notes "1-Projects"); do
        local status
        status=$(obsidian_get_property "$project" "status")

        # Check explicit status
        if [ "$status" = "completed" ] || [ "$status" = "done" ]; then
            local completed_date
            completed_date=$(obsidian_get_property "$project" "completed_date")
            if [ -n "$completed_date" ]; then
                local age
                age=$(days_between "$completed_date" "$(date_today)")
                if [ "$age" -gt "$archive_days" ]; then
                    candidates+=("| $project | $completed_date | ${age}d |")
                    continue
                fi
            fi
        fi

        # Check task completion rate
        local total_tasks completed_tasks
        total_tasks=$(obsidian_get_tasks "$project" "all" | wc -l)
        completed_tasks=$(obsidian_get_tasks "$project" "completed" | wc -l)
        if [ "$total_tasks" -gt 0 ] && [ "$completed_tasks" -eq "$total_tasks" ]; then
            candidates+=("| $project | 100% done | ${total_tasks} tasks |")
        fi
    done

    if [ ${#candidates[@]} -eq 0 ]; then
        echo "No projects to archive."
        return 0
    fi

    echo ""
    for entry in "${candidates[@]}"; do
        echo "$entry"
    done

    if confirm "Archive these projects?"; then
        for entry in "${candidates[@]}"; do
            local project
            project=$(echo "$entry" | awk -F'|' '{gsub(/^ +| +$/, "", $2); print $2}')
            local archive_path="4-Archives/$(date +%Y)/$(basename "$project")"

            obsidian_move_note "$project" "$archive_path"
            obsidian_set_property "$archive_path" "archived_date" "$(date +%Y-%m-%d)"
            obsidian_set_property "$archive_path" "status" "archived"

            echo "  Archived: $project -> $archive_path"
        done
        echo "Project archival done."
    else
        echo "Skipped."
    fi
}

# ==============================================================================
# Task 3: Broken Link Detection
# ==============================================================================

# Scan vault for broken wikilinks
# Usage: detect_broken_links
detect_broken_links() {
    local broken_count=0
    local total_scanned=0
    local total_links=0

    obsidian_ensure_running || return 1

    echo "Scanning vault for broken links..."

    for note in $(obsidian_list_notes); do
        # Skip excluded paths
        local skip=false
        for excl in $(echo "$EXCLUDE_PATHS" | tr ',' ' '); do
            if echo "$note" | grep -q "$excl"; then
                skip=true
                break
            fi
        done
        [ "$skip" = true ] && continue

        ((total_scanned++))
        local content
        content=$(obsidian_read_note "$note")
        local links
        links=$(extract_wikilinks "$content")

        if [ -z "$links" ]; then
            continue
        fi

        while IFS= read -r link_name; do
            [ -z "$link_name" ] && continue
            ((total_links++))

            if ! obsidian_note_exists "$link_name"; then
                echo "| $note | [[$link_name]] | not found |"
                ((broken_count++))
            fi
        done <<< "$links"
    done

    echo ""
    echo "Scan complete: $total_scanned notes, $total_links links, $broken_count broken"

    return $broken_count
}

# ==============================================================================
# Task 4: Health Report
# ==============================================================================

# Calculate health score (0-100)
calculate_health_score() {
    local avg_conn="$1"
    local islands="$2"
    local broken="$3"
    local untagged="$4"

    local score=100

    # Connectivity score (up to -30)
    if [ "$avg_conn" -lt 2 ]; then
        score=$((score - (2 - avg_conn) * 10))
    fi

    # Island penalty (-2 each, max -30)
    local island_penalty=$((islands * 2))
    [ "$island_penalty" -gt 30 ] && island_penalty=30
    score=$((score - island_penalty))

    # Broken link penalty (-3 each, max -20)
    local broken_penalty=$((broken * 3))
    [ "$broken_penalty" -gt 20 ] && broken_penalty=20
    score=$((score - broken_penalty))

    # Untagged penalty (-0.5 each, max -20)
    local untagged_penalty=$((untagged / 2))
    [ "$untagged_penalty" -gt 20 ] && untagged_penalty=20
    score=$((score - untagged_penalty))

    # Floor at 0
    [ "$score" -lt 0 ] && score=0

    echo "$score"
}

# Health status indicator
health_status() {
    local value="$1"
    local warn="$2"
    local crit="$3"
    local inverse="${4:-}"

    if [ -n "$inverse" ]; then
        if [ "$value" -le "$warn" ]; then echo "OK"; return; fi
        if [ "$value" -le "$crit" ]; then echo "WARN"; return; fi
        echo "CRIT"
    else
        if [ "$value" -ge "$crit" ]; then echo "OK"; return; fi
        if [ "$value" -ge "$warn" ]; then echo "WARN"; return; fi
        echo "CRIT"
    fi
}

# Generate comprehensive vault health report
# Usage: generate_health_report
generate_health_report() {
    obsidian_ensure_running || return 1

    echo "Generating health report..."

    # Gather metrics
    local total_notes
    total_notes=$(obsidian_list_notes | wc -l)

    local total_connections=0
    for note in $(obsidian_list_notes); do
        local cnt
        cnt=$(obsidian_count_links "$note")
        total_connections=$((total_connections + cnt))
    done

    local avg_connections=0
    if [ "$total_notes" -gt 0 ]; then
        avg_connections=$((total_connections / total_notes))
    fi

    local islands
    islands=$(obsidian_detect_islands 2 | wc -l)

    local broken
    broken=$(detect_broken_links 2>/dev/null | grep -c "not found" || echo 0)

    local untagged=0
    for note in $(obsidian_list_notes); do
        local tags
        tags=$(obsidian_get_note_tags "$note")
        [ -z "$tags" ] && ((untagged++))
    done

    local score
    score=$(calculate_health_score "$avg_connections" "$islands" "$broken" "$untagged")

    # Ensure output directory
    ensure_dir "$REPORT_OUTPUT_PATH"

    local report_file="${REPORT_OUTPUT_PATH}health-report-$(date +%Y-%m-%d).md"

    cat > "$report_file" << REPORT_EOF
# Vault Health Report

Generated: $(date "+%Y-%m-%d %H:%M:%S")

## Overview

| Metric | Value | Status |
|--------|-------|--------|
| **Total Notes** | $total_notes | - |
| **Total Connections** | $total_connections | - |
| **Avg Connectivity** | $avg_connections | $(health_status "$avg_connections" 2 3) |
| **Island Notes** | $islands | $(health_status "$islands" 10 20 inverse) |
| **Broken Links** | $broken | $(health_status "$broken" 5 10 inverse) |
| **Untagged Notes** | $untagged | $(health_status "$untagged" 20 50 inverse) |

## Health Score: $score/100

## Suggested Actions

### High Priority
- Fix $broken broken links
- Connect $islands island notes

### Medium Priority
- Tag $untagged untagged notes

### Low Priority
- Update tag statistics
- Review archive candidates
REPORT_EOF

    echo "Report saved: $report_file ($score/100)"
}

# ==============================================================================
# Composite Workflows
# ==============================================================================

# Run weekly maintenance (all tasks)
weekly_maintenance() {
    echo "=== Weekly Maintenance ==="
    echo ""

    echo "[1/4] Inbox Cleanup"
    inbox_cleanup 7
    echo ""

    echo "[2/4] Project Archival"
    auto_archive_projects 30
    echo ""

    echo "[3/4] Broken Link Detection"
    detect_broken_links
    echo ""

    echo "[4/4] Health Report"
    generate_health_report
    echo ""

    echo "=== Weekly Maintenance Complete ==="
}

# Run monthly maintenance (deeper scan)
monthly_maintenance() {
    echo "=== Monthly Maintenance ==="
    echo ""

    echo "[1/4] Deep Inbox Cleanup (30d)"
    inbox_cleanup 30
    echo ""

    echo "[2/4] Deep Project Archival (90d)"
    auto_archive_projects 90
    echo ""

    echo "[3/4] Full Link Scan"
    detect_broken_links
    echo ""

    echo "[4/4] Health Report"
    generate_health_report
    echo ""

    echo "=== Monthly Maintenance Complete ==="
    echo "Tip: Consider running a full vault backup."
}

# ==============================================================================
# CLI Entry Point
# ==============================================================================

case "${1:-}" in
    inbox)        inbox_cleanup "${2:-}" ;;
    archive)      auto_archive_projects "${2:-}" ;;
    links)        detect_broken_links ;;
    health)       generate_health_report ;;
    weekly)       weekly_maintenance ;;
    monthly)      monthly_maintenance ;;
    *)
        echo "Usage: $0 {inbox|archive|links|health|weekly|monthly} [options]"
        echo ""
        echo "  inbox [DAYS]     Clean inbox notes older than DAYS (default: $INBOX_CLEANUP_DAYS)"
        echo "  archive [DAYS]   Archive completed projects older than DAYS (default: $PROJECT_ARCHIVE_DAYS)"
        echo "  links            Detect broken wikilinks"
        echo "  health           Generate vault health report"
        echo "  weekly           Run weekly maintenance (all tasks)"
        echo "  monthly          Run monthly maintenance (deep scan)"
        exit 1
        ;;
esac

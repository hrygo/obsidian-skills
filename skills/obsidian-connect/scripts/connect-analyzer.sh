#!/bin/bash
# Obsidian Connect Analyzer - Knowledge Connection Analysis
# Version: 2.0.0 (2026-03-27)
# Dependencies: obsidian-skills-shared

set -e

# Load shared utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# ==============================================================================
# Main Analysis Function
# ==============================================================================

analyze_note_connections() {
    local target_note="$1"
    local options="${2:-{}}"

    # Parse options
    local depth=$(echo "$options" | jq -r '.depth // 2')
    local detect_islands=$(echo "$options" | jq -r '.detect_islands // true')
    local silent=$(echo "$options" | jq -r '.silent // false')

    # Step 1: Extract note features
    local keywords=$(extract_keywords "$(obsidian_read_note "$target_note")" 10)
    local tags=$(obsidian_get_property "$target_note" "tags")
    local content=$(obsidian_read_note "$target_note")

    # Step 2: Count current connections
    local inlinks=$(obsidian_get_backlinks "$target_note" | wc -l)
    local outlinks=$(extract_wikilinks "$content" | wc -l)
    local total_connections=$((inlinks + outlinks))

    # Step 3: Multi-dimensional search
    local similar_notes=$(search_similar_notes "$target_note" "$tags" "$keywords" "$depth")

    # Step 4: Calculate similarity scores
    local recommendations=$(calculate_recommendations "$target_note" "$similar_notes")

    # Step 5: Detect islands (if enabled)
    local islands=""
    if [ "$detect_islands" = "true" ]; then
        islands=$(detect_nearby_islands "$target_note" "$depth")
    fi

    # Step 6: Generate report
    if [ "$silent" = "false" ]; then
        generate_connection_report "$target_note" "$inlinks" "$outlinks" "$recommendations" "$islands"
    fi

    # Return structured data
    echo "$(generate_json_output "$target_note" "$inlinks" "$outlinks" "$recommendations" "$islands")"
}

# ==============================================================================
# Multi-dimensional Search
# ==============================================================================

search_similar_notes() {
    local target_note="$1"
    local tags="$2"
    local keywords="$3"
    local depth="${4:-2}"

    local similar=""

    # Dimension 1: Tag similarity (50% weight)
    for tag in ${tags//,/ }; do
        similar+=$(obsidian_search "tag:#$tag" 10)
    done

    # Dimension 2: Content similarity (30% weight)
    for keyword in ${keywords//,/ }; do
        similar+=$(obsidian_search "$keyword" 5)
    done

    # Dimension 3: Graph proximity (20% weight)
    if [ "$depth" -ge 2 ]; then
        local outlinks=$(extract_wikilinks "$(obsidian_read_note "$target_note")")
        for link in ${outlinks//,/ }; do
            local second_degree=$(obsidian_get_backlinks "$link")
            similar+="$second_degree"
        done
    fi

    # Deduplicate
    echo "$similar" | tr ' ' '\n' | grep -v "^$target_note$" | sort -u | tr '\n' ' '
}

# ==============================================================================
# Similarity Scoring
# ==============================================================================

calculate_similarity() {
    local note1="$1"
    local note2="$2"

    # Tag overlap (0-40 points)
    local tags1=$(obsidian_get_property "$note1" "tags")
    local tags2=$(obsidian_get_property "$note2" "tags")
    local tag_score=$(calculate_tag_overlap "$tags1" "$tags2")

    # Content similarity (0-30 points)
    local content1=$(obsidian_read_note "$note1")
    local content2=$(obsidian_read_note "$note2")
    local content_score=$(calculate_content_similarity "$content1" "$content2")

    # Graph distance (0-30 points)
    local distance=$(calculate_graph_distance "$note1" "$note2")
    local distance_score=$((30 - distance * 10))
    [ $distance_score -lt 0 ] && distance_score=0

    # Total score (0-100)
    local total=$((tag_score + content_score + distance_score))
    echo "$total"
}

calculate_tag_overlap() {
    local tags1="$1"
    local tags2="$2"

    local count=0
    for tag in ${tags1//,/ }; do
        if echo "$tags2" | grep -q "$tag"; then
            count=$((count + 1))
        fi
    done

    # Max 40 points
    echo $((count * 10 > 40 ? 40 : count * 10))
}

calculate_content_similarity() {
    local content1="$1"
    local content2="$2"

    # Extract keywords
    local keywords1=$(extract_keywords "$content1" 5)
    local keywords2=$(extract_keywords "$content2" 5)

    # Calculate Jaccard similarity
    local intersection=0
    for kw in ${keywords1//,/ }; do
        if echo "$keywords2" | grep -q "$kw"; then
            intersection=$((intersection + 1))
        fi
    done

    local union=$((${keywords1//,/ } ${keywords2//,/ } | tr ' ' '\n' | sort -u | wc -l))
    local similarity=$((intersection * 100 / union))

    # Scale to 0-30 points
    echo $((similarity * 30 / 100))
}

calculate_graph_distance() {
    local note1="$1"
    local note2="$2"

    # BFS to find shortest path
    local visited=""
    local queue="$note1:0"
    local max_depth=3

    while [ -n "$queue" ]; do
        local current=$(echo "$queue" | head -1)
        queue=$(echo "$queue" | tail -n +2)

        local node=$(echo "$current" | cut -d':' -f1)
        local depth=$(echo "$current" | cut -d':' -f2)

        if [ "$node" = "$note2" ]; then
            echo "$depth"
            return
        fi

        if [ $depth -ge $max_depth ]; then
            continue
        fi

        if ! echo "$visited" | grep -q "$node"; then
            visited+="$node "
            local neighbors=$(extract_wikilinks "$(obsidian_read_note "$node")")
            for neighbor in ${neighbors//,/ }; do
                queue+="$neighbor:$((depth + 1)) "
            done
        fi
    done

    # Not found within max depth
    echo "999"
}

# ==============================================================================
# Recommendation Generation
# ==============================================================================

calculate_recommendations() {
    local target_note="$1"
    local candidates="$2"
    local max_recommendations="${3:-10}"

    local recommendations=""

    for candidate in ${candidates//,/ }; do
        # Skip if already connected
        if is_already_connected "$target_note" "$candidate"; then
            continue
        fi

        # Calculate similarity
        local score=$(calculate_similarity "$target_note" "$candidate")

        # Only recommend high-score notes (>50)
        if [ $score -gt 50 ]; then
            local reason=$(generate_reason "$target_note" "$candidate")
            recommendations+="|$score|[[$candidate]]|$reason|\n"
        fi
    done

    # Sort by score
    echo -e "$recommendations" | sort -t'|' -k2 -rn | head -n "$max_recommendations"
}

generate_reason() {
    local note1="$1"
    local note2="$2"

    # Get shared tags
    local tags1=$(obsidian_get_property "$note1" "tags")
    local tags2=$(obsidian_get_property "$note2" "tags")
    local shared_tags=""

    for tag in ${tags1//,/ }; do
        if echo "$tags2" | grep -q "$tag"; then
            shared_tags+="#$tag "
        fi
    done

    if [ -n "$shared_tags" ]; then
        echo "共享标签: $shared_tags"
        return
    fi

    # Get shared keywords
    local keywords1=$(extract_keywords "$(obsidian_read_note "$note1")" 3)
    local keywords2=$(extract_keywords "$(obsidian_read_note "$note2")" 3)
    local shared_keywords=""

    for kw in ${keywords1//,/ }; do
        if echo "$keywords2" | grep -q "$kw"; then
            shared_keywords+="$kw "
        fi
    done

    if [ -n "$shared_keywords" ]; then
        echo "主题相关: $shared_keywords"
        return
    fi

    # Graph proximity
    local distance=$(calculate_graph_distance "$note1" "$note2")
    echo "图谱邻近 (距离: $distance)"
}

# ==============================================================================
# Island Detection
# ==============================================================================

detect_nearby_islands() {
    local target_note="$1"
    local depth="${2:-2}"

    local islands=""

    # Get notes within graph distance
    local nearby_notes=$(get_notes_within_distance "$target_note" "$depth")

    for note in ${nearby_notes//,/ }; do
        # Count connections
        local inlinks=$(obsidian_get_backlinks "$note" | wc -l)
        local outlinks=$(extract_wikilinks "$(obsidian_read_note "$note")" | wc -l)
        local total_connections=$((inlinks + outlinks))

        # Island definition: connections < 2
        if [ $total_connections -lt 2 ]; then
            # Analyze island reason
            local age=$(get_note_age "$note")
            local reason=""

            if [ $age -lt 7 ]; then
                reason="新笔记 (待连接)"
            else
                reason="孤立笔记 (需整合)"
            fi

            islands+="|[[$note]]|$total_connections|${age}天|$reason|\n"
        fi
    done

    echo -e "$islands"
}

get_notes_within_distance() {
    local target_note="$1"
    local max_distance="$2"

    local visited=""
    local queue="$target_note:0"
    local result=""

    while [ -n "$queue" ]; do
        local current=$(echo "$queue" | head -1)
        queue=$(echo "$queue" | tail -n +2)

        local node=$(echo "$current" | cut -d':' -f1)
        local distance=$(echo "$current" | cut -d':' -f2)

        if [ $distance -gt $max_distance ]; then
            continue
        fi

        if ! echo "$visited" | grep -q "$node"; then
            visited+="$node "
            result+="$node "

            local neighbors=$(extract_wikilinks "$(obsidian_read_note "$node")")
            for neighbor in ${neighbors//,/ }; do
                queue+="$neighbor:$((distance + 1)) "
            done
        fi
    done

    echo "$result" | tr ' ' '\n' | grep -v "^$target_note$" | sort -u | tr '\n' ' '
}

# ==============================================================================
# Report Generation
# ==============================================================================

generate_connection_report() {
    local target_note="$1"
    local inlinks="$2"
    local outlinks="$3"
    local recommendations="$4"
    local islands="$5"

    cat <<EOF
📊 关联分析报告: [[$target_note]]

## 基本信息
- 入链: $inlinks 条
- 出链: $outlinks 条
- 总连接: $((inlinks + outlinks)) 条

## 💡 推荐新连接

| 相似度 | 笔记 | 推荐理由 |
|--------|------|---------|
$recommendations

EOF

    if [ -n "$islands" ]; then
        cat <<EOF

## 🏝️ 知识孤岛 (附近)

| 笔记 | 连接数 | 年龄 | 建议 |
|------|--------|------|------|
$islands

EOF
    fi
}

generate_json_output() {
    local target_note="$1"
    local inlinks="$2"
    local outlinks="$3"
    local recommendations="$4"
    local islands="$5"

    cat <<EOF
{
  "note": "$target_note",
  "connections": {
    "inlinks": $inlinks,
    "outlinks": $outlinks,
    "total": $((inlinks + outlinks))
  },
  "recommendations": $(echo "$recommendations" | jq -Rs 'split("\n") | map(select(length > 0))'),
  "islands": $(echo "$islands" | jq -Rs 'split("\n") | map(select(length > 0))')
}
EOF
}

# ==============================================================================
# CLI Entry Point
# ==============================================================================

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    case "${1:-}" in
        analyze)
            shift
            analyze_note_connections "$@"
            ;;
        detect-islands)
            shift
            detect_nearby_islands "$@"
            ;;
        calculate-similarity)
            shift
            calculate_similarity "$@"
            ;;
        *)
            echo "Usage: $0 {analyze|detect-islands|calculate-similarity} ..."
            exit 1
            ;;
    esac
fi

#!/bin/bash
# Obsidian Graph Analyzer - Knowledge Graph Analysis Engine
# Version: 2.0.0 (2026-03-28)
# Dependencies: obsidian-skills-shared

set -e

# Load shared utilities
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# ==============================================================================
# Configuration Defaults
# ==============================================================================

GRAPH_MAX_NODES=50            # Max nodes in visualization
GRAPH_CLUSTER_MIN_SIZE=3      # Min nodes for a cluster to be "significant"
GRAPH_SNAPSHOT_DIR="Configs/graph-snapshots"
GRAPH_CONNECTION_THRESHOLD=70 # Strong connection threshold (0-100)

# ==============================================================================
# Cluster Detection
# ==============================================================================

# Louvain-approximate community detection via label propagation.
# Phase 1: Each node joins the community of its majority-neighbor.
# Phase 2: Aggregate communities and repeat until stable.
# This is a simplified Louvain suitable for bash — no modularity optimization.
detect_clusters() {
    local notes="$1"

    # --- Phase 0: Build adjacency list ---
    declare -A adj          # adj[node] = "neighbor1 neighbor2 ..."
    declare -A community    # community[node] = community_id
    local community_counter=0

    for note in $notes; do
        local links=$(extract_wikilinks "$(obsidian_read_note "$note")")
        adj[$note]="$links"

        # Initialize: each node in its own community
        community[$note]=$community_counter
        community_counter=$((community_counter + 1))
    done

    # --- Phase 1: Label propagation (iterative) ---
    # Each node adopts the most common community label among its neighbors.
    local max_iterations=10
    local changed=1
    local iteration=0

    while [ $changed -eq 1 ] && [ $iteration -lt $max_iterations ]; do
        changed=0
        iteration=$((iteration + 1))

        for note in $notes; do
            # Count community frequencies among neighbors
            declare -A freq
            local best_community=${community[$note]}
            local best_count=0

            for neighbor in ${adj[$note]}; do
                # Only count neighbors that exist in our note set
                if [ -n "${community[$neighbor]+x}" ]; then
                    local c=${community[$neighbor]}
                    freq[$c]=$(( ${freq[$c]:-0} + 1 ))

                    if [ ${freq[$c]} -gt $best_count ]; then
                        best_count=${freq[$c]}
                        best_community=$c
                    fi
                fi
            done

            if [ "$best_community" != "${community[$note]}" ]; then
                community[$note]=$best_community
                changed=1
            fi

            unset freq
        done
    done

    # --- Phase 2: Collect results ---
    declare -A cluster_members   # cluster_id -> "note1 note2 ..."
    for note in $notes; do
        local cid=${community[$note]}
        cluster_members[$cid]+="$note "
    done

    # Output: one cluster per line, notes separated by spaces
    # Filter by minimum cluster size
    for cid in "${!cluster_members[@]}"; do
        local count=$(echo "${cluster_members[$cid]}" | wc -w)
        if [ $count -ge $GRAPH_CLUSTER_MIN_SIZE ]; then
            echo "${cluster_members[$cid]}"
        fi
    done
}

# Tag-based cluster detection: group notes by shared tags.
# Simpler alternative when graph structure is sparse.
detect_tag_clusters() {
    declare -A tag_clusters   # tag -> "note1 note2 ..."

    for note in $(obsidian_list_notes); do
        local tags=$(obsidian_get_property "$note" "tags")
        for tag in ${tags//,/ }; do
            tag_clusters[$tag]+="$note "
        done
    done

    # Output clusters with 3+ notes
    for tag in "${!tag_clusters[@]}"; do
        local count=$(echo "${tag_clusters[$tag]}" | wc -w)
        if [ $count -ge $GRAPH_CLUSTER_MIN_SIZE ]; then
            echo "TAG:$tag|${tag_clusters[$tag]}"
        fi
    done
}

# ==============================================================================
# Connection Strength Analysis
# ==============================================================================

# Multi-dimensional connection strength scoring (0-100).
# Dimensions: direct link (+30), shared tags (+25), content similarity (+25), graph distance (+20).
calculate_connection_strength() {
    local note1="$1"
    local note2="$2"

    local score=0

    # --- Dimension 1: Direct wikilink (+30) ---
    if obsidian_has_connection "$note1" "$note2"; then
        score=$((score + 30))
    fi

    # --- Dimension 2: Shared tags (+25, max) ---
    local tags1=$(obsidian_get_property "$note1" "tags")
    local tags2=$(obsidian_get_property "$note2" "tags")
    local shared_count=0
    for tag in ${tags1//,/ }; do
        if echo "$tags2" | grep -q "$tag"; then
            shared_count=$((shared_count + 1))
        fi
    done
    local tag_score=$((shared_count * 5))
    [ $tag_score -gt 25 ] && tag_score=25
    score=$((score + tag_score))

    # --- Dimension 3: Content similarity (+25, max) ---
    local content1=$(obsidian_read_note "$note1")
    local content2=$(obsidian_read_note "$note2")
    local similarity=$(calculate_similarity "$content1" "$content2")
    local content_score=$((similarity / 4))
    [ $content_score -gt 25 ] && content_score=25
    score=$((score + content_score))

    # --- Dimension 4: Graph distance (+20, +10, +5) ---
    local distance=$(calculate_graph_distance "$note1" "$note2")
    case $distance in
        1) score=$((score + 20)) ;;
        2) score=$((score + 10)) ;;
        3) score=$((score + 5))  ;;
    esac

    echo "$score"
}

# BFS-based shortest path between two notes.
# Returns hop count, or 999 if not found within max_depth.
calculate_graph_distance() {
    local note1="$1"
    local note2="$2"
    local max_depth="${3:-3}"

    if [ "$note1" = "$note2" ]; then
        echo 0
        return
    fi

    local visited=""
    local queue="$note1:0"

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
            for neighbor in $neighbors; do
                queue+="$neighbor:$((depth + 1)) "
            done
        fi
    done

    echo 999
}

# Find all notes with strong connections to a target (score >= threshold).
identify_strong_connections() {
    local target="$1"
    local threshold="${2:-$GRAPH_CONNECTION_THRESHOLD}"
    local max_results="${3:-10}"

    local results=""
    local related=$(obsidian_search "$target" 20)

    for candidate in $related; do
        if [ "$candidate" != "$target" ]; then
            local strength=$(calculate_connection_strength "$target" "$candidate")
            if [ $strength -ge $threshold ]; then
                local reason=$(get_connection_reason "$target" "$candidate")
                results+="|$strength|[[$candidate]]|$reason|\n"
            fi
        fi
    done

    echo -e "$results" | sort -t'|' -k2 -rn | head -n "$max_results"
}

# Generate human-readable reason for a connection.
get_connection_reason() {
    local note1="$1"
    local note2="$2"

    # Check shared tags first
    local tags1=$(obsidian_get_property "$note1" "tags")
    local tags2=$(obsidian_get_property "$note2" "tags")
    local shared=""
    for tag in ${tags1//,/ }; do
        if echo "$tags2" | grep -q "$tag"; then
            shared+="#$tag "
        fi
    done
    [ -n "$shared" ] && echo "共享标签: $shared" && return

    # Check content overlap
    local kw1=$(extract_keywords "$(obsidian_read_note "$note1")" 3)
    local kw2=$(extract_keywords "$(obsidian_read_note "$note2")" 3)
    local shared_kw=""
    for kw in $kw1; do
        if echo "$kw2" | grep -q "$kw"; then
            shared_kw+="$kw "
        fi
    done
    [ -n "$shared_kw" ] && echo "主题相关: $shared_kw" && return

    # Graph proximity
    local dist=$(calculate_graph_distance "$note1" "$note2")
    echo "图谱邻近 (距离: $dist)"
}

# ==============================================================================
# Mermaid Graph Visualization
# ==============================================================================

# Generate a full knowledge graph in Mermaid format.
# Limits nodes to top-N by connection count for performance.
generate_mermaid_graph() {
    local max_nodes="${1:-$GRAPH_MAX_NODES}"
    local layout="${2:-TD}"  # TD (top-down), LR, RL

    # Get top notes by connection count
    local notes=$(get_notes_by_connections "$max_nodes")
    local clusters=$(detect_clusters "$notes")

    echo '```mermaid'
    echo "graph $layout"

    # Generate nodes with cluster-based styling
    local cluster_idx=0
    declare -A node_cluster_map

    for cluster in "${clusters[@]}"; do
        cluster_idx=$((cluster_idx + 1))
        for note in $cluster; do
            node_cluster_map[$note]=$cluster_idx
        done
    done

    # Generate edges
    for note in $notes; do
        local links=$(extract_wikilinks "$(obsidian_read_note "$note")")
        for link in $links; do
            if echo "$notes" | grep -q "$link"; then
                local strength=$(calculate_connection_strength "$note" "$link")
                if [ $strength -ge 70 ]; then
                    echo "    $note ==>|$strength| $link"
                elif [ $strength -ge 40 ]; then
                    echo "    $note -->|$strength| $link"
                else
                    echo "    $note -.->|$strength| $link"
                fi
            fi
        done
    done

    # Cluster subgraphs
    cluster_idx=0
    for cluster in "${clusters[@]}"; do
        cluster_idx=$((cluster_idx + 1))
        local topic=$(extract_cluster_topic "$cluster")
        echo ""
        echo "    subgraph cluster_${cluster_idx}[$topic]"
        for note in $cluster; do
            echo "        $note"
        done
        echo "    end"
    done

    # Style definitions
    echo ""
    echo "    classDef core fill:#f96,stroke:#333,stroke-width:3px"
    echo "    classDef cluster1 fill:#9ff,stroke:#333"
    echo "    classDef cluster2 fill:#9f9,stroke:#333"
    echo "    classDef cluster3 fill:#ff9,stroke:#333"
    echo "    classDef island fill:#ccc,stroke:#999,stroke-dasharray:5 5"

    echo '```'
}

# Generate an ego graph (focus on one central note and its neighbors).
generate_ego_graph() {
    local center="$1"
    local depth="${2:-2}"

    local neighbors=$(get_notes_within_distance "$center" "$depth")

    echo '```mermaid'
    echo "graph TD"
    echo "    $center[[[\"$center\"]]<br/>中心节点]"

    for node in $neighbors; do
        local strength=$(calculate_connection_strength "$center" "$node")
        if [ $strength -ge 70 ]; then
            echo "    $center ==>|$strength| $node"
        elif [ $strength -ge 40 ]; then
            echo "    $center -->|$strength| $node"
        else
            echo "    $center -.->|$strength| $node"
        fi
    done

    echo ""
    echo "    classDef center fill:#f96,stroke:#333,stroke-width:4px"
    echo "    classDef strong fill:#9f9,stroke:#333"
    echo "    classDef weak fill:#ccc,stroke:#333"
    echo "    class $center center"
    echo '```'
}

# Generate a cluster-only graph showing internal and external connections.
generate_cluster_graph() {
    local cluster="$1"
    local cluster_name="$2"

    local internal_edges=""
    local external_edges=""

    for note in $cluster; do
        local links=$(extract_wikilinks "$(obsidian_read_note "$note")")
        for link in $links; do
            if echo "$cluster" | grep -q "$link"; then
                internal_edges+="    $note --> $link\n"
            else
                external_edges+="    $note -.-> $link\n"
            fi
        done
    done

    echo '```mermaid'
    echo "graph TD"
    echo "    subgraph $cluster_name"
    echo -e "$internal_edges" | sed 's/^/        /'
    echo "    end"
    echo ""
    echo -e "$external_edges"
    echo ""
    echo "    classDef internal fill:#9ff,stroke:#333"
    echo "    classDef external fill:#ccc,stroke:#333"
    echo '```'
}

# ==============================================================================
# Evolution Tracking
# ==============================================================================

# Save a daily snapshot of graph metrics as JSON.
save_graph_snapshot() {
    ensure_dir "$GRAPH_SNAPSHOT_DIR"
    local snapshot_file="$GRAPH_SNAPSHOT_DIR/$(date_today).json"

    local total_notes=$(obsidian_list_notes | wc -l)
    local total_connections=$(count_total_links)
    local islands=$(obsidian_detect_islands 2 | wc -l)
    local clusters=$(detect_clusters "$(obsidian_list_notes)" | wc -l)

    cat > "$snapshot_file" <<EOF
{
  "date": "$(date -I)",
  "total_notes": $total_notes,
  "total_connections": $total_connections,
  "avg_connections": $((total_connections / (total_notes > 0 ? total_notes : 1))),
  "islands": $islands,
  "clusters": $clusters,
  "snapshot_version": "2.0.0"
}
EOF

    echo "$snapshot_file"
}

# Analyze evolution trend from saved snapshots.
track_evolution() {
    local days="${1:-30}"

    local snapshots=$(ls "$GRAPH_SNAPSHOT_DIR"/*.json 2>/dev/null | tail -n "$days")

    if [ -z "$snapshots" ]; then
        echo "No snapshots found. Run save_graph_snapshot first."
        return 1
    fi

    local notes_trend=""
    local connections_trend=""
    local islands_trend=""
    local first_date="" first_notes="" first_connections="" first_islands=""
    local last_date="" last_notes="" last_connections="" last_islands=""

    for snapshot in $snapshots; do
        local date=$(jq -r '.date' "$snapshot")
        local notes=$(jq -r '.total_notes' "$snapshot")
        local connections=$(jq -r '.total_connections' "$snapshot")
        local islands=$(jq -r '.islands' "$snapshot")

        notes_trend+="$date,$notes\n"
        connections_trend+="$date,$connections\n"
        islands_trend+="$date,$islands\n"

        # Track first and last for growth calculation
        if [ -z "$first_date" ]; then
            first_date=$date; first_notes=$notes; first_connections=$connections; first_islands=$islands
        fi
        last_date=$date; last_notes=$notes; last_connections=$connections; last_islands=$islands
    done

    # Calculate growth rates
    local notes_growth="N/A" connections_growth="N/A" islands_change="N/A"
    if [ $first_notes -gt 0 ]; then
        notes_growth=$(( (last_notes - first_notes) * 100 / first_notes ))
    fi
    if [ $first_connections -gt 0 ]; then
        connections_growth=$(( (last_connections - first_connections) * 100 / first_connections ))
    fi
    if [ $first_islands -gt 0 ]; then
        islands_change=$(( (last_islands - first_islands) * 100 / first_islands ))
    fi

    # Generate report
    cat <<EOF
## Graph Evolution ($days days)

| Metric | $first_date | $last_date | Change |
|--------|-------------|------------|--------|
| Notes | $first_notes | $last_notes | ${notes_growth}% |
| Connections | $first_connections | $last_connections | ${connections_growth}% |
| Islands | $first_islands | $last_islands | ${islands_change}% |

### Notes Growth Trend
$(generate_trend_chart "$notes_trend" "Notes")

### Connections Growth Trend
$(generate_trend_chart "$connections_trend" "Connections")
EOF
}

# Generate a Mermaid xychart-beta for trend visualization.
generate_trend_chart() {
    local trend_data="$1"
    local title="$2"

    local dates=$(echo -e "$trend_data" | cut -d',' -f1 | tr '\n' ',' | sed 's/,$//')
    local values=$(echo -e "$trend_data" | cut -d',' -f2 | tr '\n' ',' | sed 's/,$//')
    local max_val=$(echo -e "$trend_data" | cut -d',' -f2 | sort -rn | head -1)

    echo '```mermaid'
    echo "xychart-beta"
    echo "    title \"$title\""
    echo "    x-axis [$dates]"
    echo "    y-axis \"Count\" 0 --> $max_val"
    echo "    line [$values]"
    echo '```'
}

# ==============================================================================
# Island Integration
# ==============================================================================

# Detect islands and generate integration suggestions.
detect_and_suggest_integrations() {
    local islands=$(obsidian_detect_islands 2)
    local count=$(echo "$islands" | wc -l)

    cat <<EOF
## Island Detection Results

Found $count island notes (connections < 2):

| Note | Connections | Age | Suggestion |
|------|-------------|-----|------------|
EOF

    for note in $islands; do
        local content=$(obsidian_read_note "$note")
        local tags=$(obsidian_get_property "$note" "tags")
        local age=$(get_note_age "$note")
        local inlinks=$(obsidian_get_backlinks "$note" | wc -l)
        local outlinks=$(extract_wikilinks "$content" | wc -l)
        local total=$((inlinks + outlinks))

        local suggestion=""
        if [ $total -eq 0 ] && [ $age -gt 30 ]; then
            suggestion="Archive (no connections, $age days old)"
        elif [ $total -eq 0 ]; then
            suggestion="Connect to related notes"
        else
            suggestion="Strengthen existing links"
        fi

        echo "| [[$note]] | $total | ${age}d | $suggestion |"
    done
}

# ==============================================================================
# Helper Functions
# ==============================================================================

# Get top-N notes sorted by total connection count.
get_notes_by_connections() {
    local max="${1:-$GRAPH_MAX_NODES}"
    local result=""

    for note in $(obsidian_list_notes); do
        local inlinks=$(obsidian_get_backlinks "$note" | wc -l)
        local outlinks=$(extract_wikilinks "$(obsidian_read_note "$note")" | wc -l)
        echo "$((inlinks + outlinks)) $note"
    done | sort -rn | head -n "$max" | awk '{print $2}'
}

# Count total wikilinks across all notes.
count_total_links() {
    local total=0
    for note in $(obsidian_list_notes); do
        local links=$(extract_wikilinks "$(obsidian_read_note "$note")" | wc -l)
        total=$((total + links))
    done
    echo "$total"
}

# Extract a topic name from a cluster of notes.
extract_cluster_topic() {
    local cluster="$1"
    local all_keywords=""

    for note in $cluster; do
        all_keywords+=" $(extract_keywords "$(obsidian_read_note "$note")" 3)"
    done

    # Most frequent keyword becomes the cluster topic
    echo "$all_keywords" | tr ' ' '\n' | sort | uniq -c | sort -rn | head -1 | awk '{print $2}'
}

# Get all notes within N hops from a center note.
get_notes_within_distance() {
    local center="$1"
    local max_distance="${2:-2}"

    local visited=""
    local queue="$center:0"
    local result=""

    while [ -n "$queue" ]; do
        local current=$(echo "$queue" | head -1)
        queue=$(echo "$queue" | tail -n +2)

        local node=$(echo "$current" | cut -d':' -f1)
        local distance=$(echo "$current" | cut -d':' -f2)

        [ $distance -gt $max_distance ] && continue

        if ! echo "$visited" | grep -q "$node"; then
            visited+="$node "
            [ "$node" != "$center" ] && result+="$node "
            local neighbors=$(extract_wikilinks "$(obsidian_read_note "$node")")
            for neighbor in $neighbors; do
                queue+="$neighbor:$((distance + 1)) "
            done
        fi
    done

    echo "$result" | tr ' ' '\n' | sort -u | tr '\n' ' '
}

# Get note age in days.
get_note_age() {
    local note="$1"
    local ctime=$(obsidian property:get name="created" file="$note" 2>/dev/null)
    if [ -n "$ctime" ]; then
        days_between "$ctime" "$(date_today)"
    else
        echo 0
    fi
}

# ==============================================================================
# CLI Entry Point
# ==============================================================================

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
    case "${1:-}" in
        detect-clusters)
            shift
            detect_clusters "$@"
            ;;
        detect-tag-clusters)
            shift
            detect_tag_clusters "$@"
            ;;
        connection-strength)
            shift
            calculate_connection_strength "$@"
            ;;
        strong-connections)
            shift
            identify_strong_connections "$@"
            ;;
        mermaid-graph)
            shift
            generate_mermaid_graph "$@"
            ;;
        ego-graph)
            shift
            generate_ego_graph "$@"
            ;;
        cluster-graph)
            shift
            generate_cluster_graph "$@"
            ;;
        save-snapshot)
            shift
            save_graph_snapshot "$@"
            ;;
        track-evolution)
            shift
            track_evolution "$@"
            ;;
        detect-islands)
            shift
            detect_and_suggest_integrations "$@"
            ;;
        *)
            echo "Usage: $0 {detect-clusters|detect-tag-clusters|connection-strength|"
            echo "            strong-connections|mermaid-graph|ego-graph|cluster-graph|"
            echo "            save-snapshot|track-evolution|detect-islands} ..."
            exit 1
            ;;
    esac
fi

#!/usr/bin/env bash
# brainstorm-engine.sh - Core brainstorming engine for Obsidian
# Version: 2.0.0
# Dependencies: obsidian-skills-shared

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# --- Configuration ---

BRAINSTORM_MAX_CONCEPTS="${BRAINSTORM_MAX_CONCEPTS:-20}"
BRAINSTORM_MAX_IDEAS="${BRAINSTORM_MAX_IDEAS:-50}"
BRAINSTORM_MIN_SCORE="${BRAINSTORM_MIN_SCORE:-60}"
BRAINSTORM_FEASIBILITY_WEIGHT="${BRAINSTORM_FEASIBILITY_WEIGHT:-0.5}"
BRAINSTORM_IMPACT_WEIGHT="${BRAINSTORM_IMPACT_WEIGHT:-0.5}"
BRAINSTORM_NODE_LIMIT="${BRAINSTORM_NODE_LIMIT:-15}"

# --- Core Functions ---

# generate_ideas: Combine concepts into creative ideas with scoring
# Args: $1=concepts (newline-separated), $2=question (optional)
generate_ideas() {
  local concepts="$1"
  local question="${2:-}"
  local ideas=""

  local concept_array=()
  while IFS= read -r line; do
    [[ -n "$line" ]] && concept_array+=("$line")
  done <<< "$concepts"

  local count=${#concept_array[@]}
  if [[ $count -lt 2 ]]; then
    echo "Need at least 2 concepts to generate ideas" >&2
    return 1
  fi

  for ((i = 0; i < count; i++)); do
    for ((j = i + 1; j < count; j++)); do
      local c1="${concept_array[$i]}"
      local c2="${concept_array[$j]}"

      local idea="${c1} x ${c2}"
      local feasibility
      local impact
      feasibility=$(evaluate_feasibility "$idea")
      impact=$(evaluate_impact "$idea")

      local score
      score=$(echo "$feasibility $BRAINSTORM_FEASIBILITY_WEIGHT $impact $BRAINSTORM_IMPACT_WEIGHT" | \
        awk "{ printf \"%.0f\", \$1 * \$2 + \$3 * \$4 }")

      if [[ "$score" -ge "$BRAINSTORM_MIN_SCORE" ]]; then
        ideas+="${idea}|${c1}|${c2}|${feasibility}|${impact}|${score}"$'\n'
      fi
    done
  done

  # Sort by score descending, limit to top ideas
  echo "$ideas" | sort -t'|' -k6 -rn | head -n "$BRAINSTORM_MAX_IDEAS"
}

# cluster_concepts: Group concepts by thematic similarity
# Args: $1=concepts (newline-separated)
cluster_concepts() {
  local concepts="$1"
  local clusters=""

  # Extract tags/keywords from concepts for grouping
  local tags
  tags=$(echo "$concepts" | grep -oE '#[^ ]+' | sort -u)

  local cluster_id=0
  while IFS= read -r tag; do
    [[ -z "$tag" ]] && continue
    local cluster_name="${tag#\#}"
    local members
    members=$(echo "$concepts" | grep "$tag" || true)

    if [[ -n "$members" ]]; then
      clusters+="## Cluster $((++cluster_id)): ${cluster_name}"$'\n'
      while IFS= read -r member; do
        [[ -n "$member" ]] && clusters+="- ${member}"$'\n'
      done <<< "$members"
      clusters+=$'\n'
    fi
  done <<< "$tags"

  # Handle unclustered concepts
  local unclustered
  unclustered=$(echo "$concepts" | grep -v "$(echo "$tags" | tr '\n' '|' | sed 's/|$//')" || true)
  if [[ -n "$unclustered" ]]; then
    clusters+="## Cluster $((++cluster_id)): Other"$'\n'
    while IFS= read -r line; do
      [[ -n "$line" ]] && clusters+="- ${line}"$'\n'
    done <<< "$unclustered"
  fi

  echo "$clusters"
}

# create_concept_map: Generate Mermaid concept map from concepts and edges
# Args: $1=question, $2=concepts (newline-separated), $3=edges (optional)
create_concept_map() {
  local question="$1"
  local concepts="$2"
  local edges="${3:-}"

  local safe_question
  safe_question=$(echo "$question" | sed 's/"/\\"/g')

  echo '```mermaid'
  echo 'graph TD'

  # Core question node
  echo "    A[\"${safe_question}\"]"

  # Concept nodes (limit to configured max)
  local node_id=66  # Start from 'B'
  local node_ids=()
  local count=0
  while IFS= read -r concept; do
    [[ -z "$concept" ]] && continue
    ((count++))
    [[ $count -gt $BRAINSTORM_NODE_LIMIT ]] && break

    local id
    id=$(printf "\\$(printf '%03o' "$node_id")")
    node_ids+=("$id")
    local safe_concept
    safe_concept=$(echo "$concept" | sed 's/"/\\"/g')
    echo "    ${id}[\"${safe_concept}\"]"

    ((node_id++))
  done <<< "$concepts"

  # Edges from core to concepts
  for id in "${node_ids[@]}"; do
    echo "    A --> ${id}"
  done

  # Custom edges (if provided, format: from|to|label)
  if [[ -n "$edges" ]]; then
    while IFS='|' read -r from to label; do
      [[ -z "$from" || -z "$to" ]] && continue
      if [[ -n "$label" ]]; then
        echo "    ${from} -->|${label}| ${to}"
      else
        echo "    ${from} --> ${to}"
      fi
    done <<< "$edges"
  fi

  # Styles
  echo ''
  echo '    classDef core fill:#f96,stroke:#333,stroke-width:3px'
  echo '    classDef concept fill:#9ff,stroke:#333,stroke-width:2px'
  echo '    classDef idea fill:#9f9,stroke:#333,stroke-width:1px'
  echo ''
  echo '    class A core'
  local first_concept=true
  for id in "${node_ids[@]}"; do
    if [[ "$first_concept" == true ]]; then
      echo "    class ${id} concept"
      first_concept=false
    else
      echo "    class ${id} idea"
    fi
  done

  echo '```'
}

# export_session: Generate a complete brainstorm report as a Markdown note
# Args: $1=question, $2=concepts, $3=ideas (scored), $4=mermaid_diagram
export_session() {
  local question="$1"
  local concepts="$2"
  local ideas="$3"
  local mermaid_diagram="$4"

  local report_name
  report_name="brainstorm-$(date +%Y%m%d-%H%M)"
  local report_path="0-Inbox/${report_name}.md"

  cat > "$report_path" << REPORT_EOF
---
type: brainstorm
created: $(date -Iseconds)
question: "${question}"
tags:
  - brainstorm
  - creative
  - inbox
---

# Brainstorm: ${question}

> Generated: $(date "+%Y-%m-%d %H:%M:%S")

## Core Question

${question}

## Inspiration Sources (Aggregated Notes)

| Note | Tags | Key Points |
|------|------|------------|
$(echo "$concepts" | while IFS='|' read -r note tags points; do
    [[ -z "$note" ]] && continue
    echo "| ${note} | ${tags} | ${points} |"
  done)

## Concept Map

${mermaid_diagram}

## Creative Ideas (Top 10)

| Idea | Source A | Source B | Feasibility | Impact | Score |
|------|----------|----------|-------------|--------|-------|
$(echo "$ideas" | head -10 | while IFS='|' read -r idea s1 s2 fea imp sc; do
    [[ -z "$idea" ]] && continue
    echo "| ${idea} | ${s1} | ${s2} | ${fea} | ${imp} | **${sc}** |"
  done)

## Action Plan

### Immediate (This Week)
- [ ] Review top 3 ideas
- [ ] Validate feasibility assumptions

### Short-term (This Month)
- [ ] Prototype best idea
- [ ] Gather feedback

### Long-term (This Quarter)
- [ ] Full implementation
- [ ] Measure impact

---

#brainstorm #creative #inbox
REPORT_EOF

  echo "$report_path"
}

# --- Scoring Helpers ---

evaluate_feasibility() {
  local idea="$1"
  local score=50

  # Technical feasibility
  echo "$idea" | grep -qiE "CLI|API|tool|plugin|automation" && score=$((score + 20))
  # Time cost
  echo "$idea" | grep -qiE "quick|simple|auto" && score=$((score + 10))
  echo "$idea" | grep -qiE "complex|long-term|rewrite" && score=$((score - 10))
  # Resource needs
  echo "$idea" | grep -qiE "free|built-in|existing" && score=$((score + 10))
  echo "$idea" | grep -qiE "paid|external|new" && score=$((score - 10))

  echo "$score"
}

evaluate_impact() {
  local idea="$1"
  local score=50

  # Efficiency gain
  echo "$idea" | grep -qiE "efficiency|fast|automat" && score=$((score + 20))
  # Coverage
  echo "$idea" | grep -qiE "global|all|overall|system" && score=$((score + 15))
  # Innovation
  echo "$idea" | grep -qiE "AI|smart|innov" && score=$((score + 15))

  echo "$score"
}

# --- Main (for CLI usage) ---

if [[ "${1:-}" == "--help" ]]; then
  cat << 'HELP'
Usage: brainstorm-engine.sh <command> [args]

Commands:
  generate_ideas <concepts_file> [question]
  cluster_concepts <concepts_file>
  create_concept_map <question> <concepts_file> [edges_file]
  export_session <question> <concepts_file> <ideas_file> <diagram_file>

Environment:
  BRAINSTORM_MAX_CONCEPTS   Max concepts to aggregate (default: 20)
  BRAINSTORM_MAX_IDEAS      Max ideas to generate (default: 50)
  BRAINSTORM_MIN_SCORE      Minimum score threshold (default: 60)
HELP
  exit 0
fi

---
name: obsidian-brainstorm
version: 2.0.0
description: >
  Obsidian 头脑风暴引擎 v2 - 聚合灵感、概念聚类、生成概念图、导出会话。
  **主动使用场景**：用户说"头脑风暴"、"创意"、"发散思维"、"SCAMPER"、"六顶思考帽"、"灵感"、"点子"、"brainstorm"时**必须激活**。
dependencies:
  - obsidian-skills-shared
---

# Obsidian Brainstorm Engine v2.0.0

AI-powered brainstorming tool for Obsidian vaults. Aggregates inspirations,
clusters concepts, generates Mermaid concept maps, and exports structured reports.

## Architecture

```
obsidian-brainstorm/
  SKILL.md                      <- You are here
  scripts/
    brainstorm-engine.sh        <- Core engine (generate, cluster, map, export)
  references/
    techniques.md               <- SCAMPER, Six Hats, Mind Map, Reverse Thinking
```

**Shared library**: `obsidian-skills-shared` provides `utils.sh` and `obsidian-helpers.sh`.

---

## Core Features

### 1. Inspiration Aggregation

Search vault for related notes by keywords and tags, deduplicate, extract key concepts.

**Steps**:
1. Parse user question into keywords
2. Search notes by keywords (limit 10/keyword)
3. Infer related tags and search by tag (limit 5/tag)
4. Deduplicate and return top 20 unique notes
5. Extract title, tags, key points from each note

**Example output**:

```
## Inspiration Sources

| Note                   | Tags            | Key Points                  |
|------------------------|-----------------|-----------------------------|
| [[Knowledge Graph]]    | #obsidian/tech  | Graph analysis, island det. |
| [[AI Writing]]         | #ai/tools       | Auto-generate, smart rec.   |
| [[Automation Flow]]    | #efficiency     | Quick capture, maintenance   |
```

---

### 2. Concept Clustering

Group related concepts by thematic similarity using tag-based clustering.

**Steps**:
1. Extract tags from aggregated concepts
2. Group concepts sharing the same tag into clusters
3. Assign remaining concepts to "Other" cluster
4. Output hierarchical cluster view

**Example output**:

```
## Cluster 1: ai
- AI-assisted knowledge graph analysis
- Smart tag recommendation system

## Cluster 2: automation
- Automated daily maintenance bot
- Quick capture mechanism

## Cluster 3: Other
- Regular review sessions
```

---

### 3. Concept Map Generation

Generate Mermaid diagrams visualizing concept relationships.

**Steps**:
1. Define core question as root node (A)
2. Add concept nodes (B, C, D, ...) up to configured limit
3. Connect root to all concepts
4. Apply cross-connections from edge analysis
5. Apply style classes (core, concept, idea)

**Example Mermaid output**:

```mermaid
graph TD
    A["How to improve Obsidian KM efficiency?"]

    B["AI-assisted analysis"]
    C["Automated workflows"]
    D["Knowledge graph optimization"]
    E["Quick capture mechanism"]
    F["Regular maintenance"]

    A --> B
    A --> C
    A --> D
    A --> E
    A --> F

    B -->|enhances| D
    C -->|includes| E
    C -->|depends on| F

    classDef core fill:#f96,stroke:#333,stroke-width:3px
    classDef concept fill:#9ff,stroke:#333,stroke-width:2px

    class A core
    class B,C,D,E,F concept
```

---

### 4. Session Export

Generate a complete Markdown brainstorm report saved to `0-Inbox/`.

**Steps**:
1. Compile question, concepts, scored ideas, and diagram
2. Render Markdown with frontmatter (type: brainstorm)
3. Include top 10 ideas with feasibility/impact/score
4. Add action plan template (week/month/quarter)
5. Save to `0-Inbox/brainstorm-YYYYMMDD-HHMM.md`

**Report structure**:

```markdown
---
type: brainstorm
created: 2026-03-28T14:30:00+08:00
question: "..."
tags: [brainstorm, creative, inbox]
---

# Brainstorm: [question]

## Inspiration Sources    <- aggregated notes table
## Concept Map            <- Mermaid diagram
## Creative Ideas (Top 10) <- scored idea table
## Action Plan            <- week/month/quarter todos
```

---

## Usage Examples

### Full Brainstorm Session

```
User: brainstorm: How to improve Obsidian KM efficiency?

Step 1 - Parse: keywords = [Obsidian, KM, efficiency]
Step 2 - Aggregate: found 15 related notes
Step 3 - Cluster: 4 thematic clusters identified
Step 4 - Generate: 23 creative ideas scored
Step 5 - Export: report saved to 0-Inbox/brainstorm-20260328-1430.md
```

### Quick Brainstorm

```
User: quick brainstorm: improve React performance

3 ideas from 5 related notes:

1. Virtual long lists (feasibility: 85, impact: 90, score: 88)
   Source: [[Perf Optimization]] x [[React Lists]]
2. Lazy-load components (feasibility: 90, impact: 80, score: 85)
   Source: [[Code Splitting]] x [[Component Optimization]]
3. React.memo optimization (feasibility: 95, impact: 70, score: 83)
   Source: [[React Hooks]] x [[Performance Analysis]]

Recommended: Virtual long lists
Generate full report? (yes/no)
```

### Concept Map Only

```
User: concept map: knowledge management system architecture

Scanning related notes... extracted 8 core concepts.

[Mermaid graph generated]

Save as note? (yes/no)
```

---

## Advanced Techniques (via references/)

| Technique          | Best For                    | Reference                   |
|--------------------|-----------------------------|-----------------------------|
| SCAMPER            | Systematic idea generation  | `references/techniques.md`  |
| Six Thinking Hats  | Multi-perspective analysis  | `references/techniques.md`  |
| Mind Mapping       | Visual brainstorming        | `references/techniques.md`  |
| Reverse Thinking   | Unblocking stuck problems   | `references/techniques.md`  |
| First Principles   | Challenging assumptions     | `references/techniques.md`  |

Apply these techniques when the user explicitly requests a specific method,
or when standard brainstorming yields insufficient results.

---

## Configuration

Environment variables for `brainstorm-engine.sh`:

| Variable                    | Default | Description                |
|-----------------------------|---------|----------------------------|
| `BRAINSTORM_MAX_CONCEPTS`   | 20      | Max notes to aggregate     |
| `BRAINSTORM_MAX_IDEAS`      | 50      | Max ideas to generate      |
| `BRAINSTORM_MIN_SCORE`      | 60      | Minimum score threshold    |
| `BRAINSTORM_FEASIBILITY_WT` | 0.5     | Feasibility weight         |
| `BRAINSTORM_IMPACT_WT`      | 0.5     | Impact weight              |
| `BRAINSTORM_NODE_LIMIT`     | 15      | Max nodes in concept map   |

---

## Script Reference

```bash
# Source the engine
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../obsidian-skills-shared/scripts/common/utils.sh"
source "$SCRIPT_DIR/../obsidian-skills-shared/scripts/common/obsidian-helpers.sh"

# Available functions
generate_ideas "$concepts" "$question"    # Combine + score ideas
cluster_concepts "$concepts"              # Group by theme
create_concept_map "$question" "$concepts" "$edges"  # Mermaid output
export_session "$question" "$concepts" "$ideas" "$diagram"  # Full report
```

---

## Changelog

### v2.0.0 (2026-03-28)

- **Breaking**: Restructured into progressive disclosure (SKILL.md + scripts/ + references/)
- **New**: `brainstorm-engine.sh` with standalone CLI functions
- **New**: `references/techniques.md` with SCAMPER, Six Hats, Mind Map, Reverse Thinking
- **Improved**: Shared library dependency via `obsidian-skills-shared`
- **Removed**: Inline configuration YAML (now env vars)
- **Removed**: Inline technique definitions (now in references/)

### v1.0.0 (Initial)

- Monolithic SKILL.md with all logic inline
- Basic inspiration aggregation, concept graph, SCAMPER, Six Hats

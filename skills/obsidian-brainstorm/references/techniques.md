# Brainstorming Techniques & Methods

> Reference guide for structured brainstorming approaches.
> Used by `obsidian-brainstorm` skill v2.0.0.

---

## 1. SCAMPER Innovation Method

A systematic creativity technique that explores seven dimensions of an idea.

| Letter | Dimension     | Prompt Question                       |
|--------|---------------|---------------------------------------|
| S      | Substitute    | What can be replaced?                 |
| C      | Combine       | What can be merged?                   |
| A      | Adapt         | What can be borrowed from elsewhere?  |
| M      | Modify/Magnify| What can be enlarged or altered?      |
| P      | Put to use    | What other purposes are possible?     |
| E      | Eliminate     | What can be removed or simplified?    |
| R      | Reverse       | What happens if we flip it?           |

### SCAMPER Workflow

```
For each concept:
  1. Apply all 7 dimensions sequentially
  2. Record every idea without judgment
  3. Score each variant (feasibility x impact)
  4. Cluster results by theme
  5. Select top candidates for deeper analysis
```

### SCAMPER Example (AI Knowledge Graph)

- **Substitute**: Replace manual tagging with AI-auto-classification
- **Combine**: Merge graph visualization + search interface
- **Adapt**: Apply social-network algorithms to note connections
- **Modify**: Scale node size by connection count
- **Put to use**: Use graph for content gap analysis
- **Eliminate**: Remove unused tags automatically
- **Reverse**: Start from desired outcome, trace back to current state

---

## 2. Six Thinking Hats

Parallel thinking method by Edward de Bono. Each hat represents a perspective.

| Hat       | Color  | Focus              | Key Questions                     |
|-----------|--------|--------------------|-----------------------------------|
| White     | Circle | Facts & Data       | What do we know? What is missing? |
| Red       | Circle | Emotion & Intuition| How do we feel about this?        |
| Black     | Circle | Risks & Criticism  | What could go wrong?              |
| Yellow    | Circle | Optimism & Benefits| What are the best outcomes?       |
| Green     | Circle | Creativity & Growth| What new ideas emerge?            |
| Blue      | Circle | Process & Control  | What is the next step?            |

### Hat Sequence for Brainstorming

```
Recommended order:
  Blue  (define the question)
  -> White (gather facts from notes)
  -> Green (generate ideas freely)
  -> Yellow (evaluate benefits)
  -> Black (assess risks)
  -> Red (gut check)
  -> Blue (decide next steps)
```

### Application Pattern

```
For each creative idea:
  1. White Hat: List all known facts from Obsidian vault
  2. Red Hat: Quick intuitive reaction (30 seconds)
  3. Black Hat: Identify 3 potential failure modes
  4. Yellow Hat: Identify 3 potential benefits
  5. Green Hat: Generate 3 variations or improvements
  6. Blue Hat: Summarize and assign action items
```

---

## 3. Mind Mapping

Visual brainstorming that radiates from a central concept.

### Structure

```
                    ┌── Sub-topic 1
                    │
Central Topic ──────┼── Sub-topic 2 ──── Detail 2a
                    │                    Detail 2b
                    └── Sub-topic 3
```

### Mind Mapping Steps

1. **Center**: Write the core question in the center
2. **Branch**: Add 4-6 major branches (themes/categories)
3. **Expand**: Each branch gets 3-5 sub-branches
4. **Connect**: Draw cross-connections between branches
5. **Prune**: Remove weak branches, strengthen strong ones

### Mermaid Template for Mind Maps

```mermaid
mindmap
  root((Central Topic))
    Branch 1
      Sub-item 1a
      Sub-item 1b
    Branch 2
      Sub-item 2a
      Sub-item 2b
    Branch 3
      Sub-item 3a
      Sub-item 3b
```

### Obsidian Integration

- Use tags as natural branch identifiers
- Link branches to existing notes with `[[]]`
- Color-code by MOC (Map of Content) membership
- Export as Mermaid for rendering in Obsidian

---

## 4. Reverse Thinking (Inversion)

Instead of asking "How do I succeed?", ask "How do I fail?" then invert.

### Inversion Framework

```
1. Define the goal
2. Invert: "How would I guarantee failure?"
3. List all failure modes
4. Invert each failure mode into a success principle
5. Prioritize by impact
```

### Example

| Failure Mode (Inverted)     | Success Principle              |
|------------------------------|--------------------------------|
| Never review notes           | Weekly review sessions         |
| No consistent tagging        | Auto-tag with AI assistance    |
| Accumulate without connecting| Link each note to 2+ others    |
| No periodic cleanup          | Monthly vault maintenance      |
| Siloed knowledge             | Cross-topic concept mapping    |

---

## 5. First Principles Thinking

Decompose a problem to its fundamental truths, then rebuild.

### Steps

```
1. Identify the problem and current assumptions
2. Break down into fundamental truths (indisputable facts)
3. Challenge each assumption
4. Reconstruct from fundamentals
5. Validate against reality
```

### Template

```markdown
## First Principles Analysis: [Problem]

### Current Assumptions
- Assumption 1: ...
- Assumption 2: ...

### Fundamental Truths
- Truth 1: ...
- Truth 2: ...

### Reconstructed Solution
- [Built from truths, not assumptions]

### Validation
- [Test against evidence]
```

---

## Technique Selection Guide

| Situation                    | Best Technique        |
|------------------------------|-----------------------|
| Stuck on a problem           | Reverse Thinking      |
| Need many ideas fast         | SCAMPER               |
| Complex multi-angle decision | Six Thinking Hats     |
| Visual learner               | Mind Mapping          |
| Challenging assumptions      | First Principles      |
| Combining existing concepts  | SCAMPER (Combine)     |
| Risk assessment              | Six Hats (Black)      |

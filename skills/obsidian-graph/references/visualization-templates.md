# Mermaid Visualization Templates

## Overview

The obsidian-graph skill generates three types of Mermaid visualizations. This document provides templates and customization options.

---

## 1. Global Knowledge Graph

Full vault overview with cluster subgraphs.

### Template

```mermaid
graph TD
    subgraph cluster_1[react]
        React_Hooks --> useState
        React_Hooks --> useEffect
        useState --> State_Management
    end

    subgraph cluster_2[go]
        Concurrency --> Channels
        Error_Handling --> Testing
    end

    React_Hooks -.->|35| Error_Handling

    classDef core fill:#f96,stroke:#333,stroke-width:3px
    classDef cluster1 fill:#9ff,stroke:#333
    classDef cluster2 fill:#9f9,stroke:#333
    classDef cluster3 fill:#ff9,stroke:#333
    classDef island fill:#ccc,stroke:#999,stroke-dasharray:5 5
```

### Edge Styles

| Strength | Style | Mermaid Syntax | Visual |
|----------|-------|----------------|--------|
| >= 70 | Thick arrow | `==>\|score\|` | Solid thick line |
| 40-69 | Normal arrow | `-->\|score\|` | Solid line |
| < 40 | Dotted arrow | `-.->\|score\|` | Dashed line |

### Color Palette

| Element | Color | Hex | Meaning |
|---------|-------|-----|---------|
| Core node | Orange | `#f96` | Hub with 10+ connections |
| Cluster 1 | Cyan | `#9ff` | First detected cluster |
| Cluster 2 | Green | `#9f9` | Second detected cluster |
| Cluster 3 | Yellow | `#ff9` | Third detected cluster |
| Island | Gray | `#ccc` | Note with < 2 connections |

### Layout Options

| Layout | Direction | Best For |
|--------|-----------|----------|
| `TD` | Top to Down | Hierarchical knowledge |
| `LR` | Left to Right | Process flows |
| `RL` | Right to Left | Reverse flows |

---

## 2. Ego Graph (Focus View)

Single note and its neighbors, centered.

### Template

```mermaid
graph TD
    React_Hooks[["React Hooks"]<br/>中心节点]
    React_Hooks ==>|95| useState
    React_Hooks ==>|88| useEffect
    React_Hooks -->|65| State_Management
    React_Hooks -.->|30| Error_Handling

    classDef center fill:#f96,stroke:#333,stroke-width:4px
    classDef strong fill:#9f9,stroke:#333
    classDef weak fill:#ccc,stroke:#333
    class React_Hooks center
```

### Depth Settings

| Depth | Neighbors | Use Case |
|-------|-----------|----------|
| 1 | Direct connections only | Quick overview |
| 2 | Friends of friends | Standard analysis |
| 3 | Extended network | Deep exploration |

---

## 3. Cluster Graph

Single cluster with internal/external connection distinction.

### Template

```mermaid
graph TD
    subgraph "Frontend Cluster"
        React_Hooks --> useState
        React_Hooks --> useEffect
        useState --> State_Management
        useEffect --> Performance
    end

    React_Hooks -.-> Concurrency
    State_Management -.-> API_Design

    classDef internal fill:#9ff,stroke:#333
    classDef external fill:#ccc,stroke:#333
```

### Connection Types

| Type | Style | Meaning |
|------|-------|---------|
| Internal | `-->` solid | Within cluster |
| External | `-.->` dashed | Cross-cluster |

---

## 4. Evolution Chart (Trend)

Time-series chart using xychart-beta.

### Template

```mermaid
xychart-beta
    title "Notes Growth"
    x-axis [2026-02-25,2026-03-05,2026-03-15,2026-03-25]
    y-axis "Count" 0 --> 240
    line [220,225,230,234]
```

### Chart Types

| Chart | Use Case | Mermaid Type |
|-------|----------|--------------|
| Notes growth | Track vault size | `xychart-beta` line |
| Connection growth | Track network density | `xychart-beta` line |
| Island reduction | Track integration | `xychart-beta` line |

---

## 5. Customization

### Adding Custom Styles

```mermaid
classDef custom fill:#e1d5e7,stroke:#9673a6,stroke-width:2px
class MyNote custom
```

### Recommended Color Palettes

**Warm palette (default):**
- Core: `#f96` (orange)
- Cluster 1: `#9ff` (cyan)
- Cluster 2: `#9f9` (green)
- Cluster 3: `#ff9` (yellow)

**Cool palette (alternative):**
- Core: `#6cf` (blue)
- Cluster 1: `#c9f` (purple)
- Cluster 2: `#9cf` (light blue)
- Cluster 3: `#fc9` (peach)

**Pastel palette (soft):**
- Core: `#faa` (soft red)
- Cluster 1: `#afa` (soft green)
- Cluster 2: `#aaf` (soft blue)
- Cluster 3: `#ffa` (soft yellow)

---

## Performance Guidelines

### Node Limits

| Nodes | Rendering | Recommended |
|-------|-----------|-------------|
| < 20 | Instant | Ego graphs |
| 20-50 | Fast (< 1s) | Cluster graphs |
| 50-100 | Moderate | Full graph |
| > 100 | Slow | Filter top-N only |

### Optimization Strategies

1. **Top-N filtering**: Only include notes with highest connection count
2. **Cluster subgraphs**: Limit to top 5 clusters
3. **Edge filtering**: Hide edges below strength threshold
4. **Incremental updates**: Only regenerate changed portions

---

## References

- [Mermaid Graph Documentation](https://mermaid.js.org/syntax/flowchart.html)
- [Mermaid XYChart](https://mermaid.js.org/syntax/xyChart.html)
- [Obsidian Graph View](https://help.obsidian.md/Graph+view)

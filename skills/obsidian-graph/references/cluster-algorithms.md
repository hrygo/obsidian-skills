# Cluster Detection Algorithms

## Overview

The obsidian-graph skill uses two complementary approaches to detect knowledge clusters in Obsidian vaults.

---

## 1. Label Propagation (Louvain Approximate)

### Algorithm

This is a simplified Louvain community detection adapted for bash environments. It uses iterative label propagation rather than modularity optimization.

```
Input: Set of notes with their wikilink connections
Output: Groupings of notes into knowledge clusters

Phase 0 - Initialization:
  For each note:
    community[note] = unique_id
    adj[note] = extract_wikilinks(content)

Phase 1 - Label Propagation (iterate up to 10 times):
  For each note:
    Count community labels among neighbors
    Adopt the majority community label
    If any node changes label → repeat

Phase 2 - Collection:
  Group notes by final community label
  Filter: only clusters with >= 3 nodes are "significant"
```

### Complexity

| Metric | Value |
|--------|-------|
| Time | O(V * E * iterations) |
| Space | O(V + E) |
| Iterations | Typically 3-5 for convergence |
| Max iterations | 10 (configurable) |

### Convergence Guarantee

Label propagation always converges because each iteration either:
- Reduces the number of communities (nodes merge), or
- Reaches a stable state (no changes)

Each iteration is monotonically non-increasing in community count.

### Example

```
Notes: A→B, B→C, C→D, D→E, E→F, X→Y, Y→Z

Iteration 1:
  A joins B's community
  B joins C's community  → {A,B,C,D,E,F} forming
  X joins Y's community
  Y joins Z's community  → {X,Y,Z} forming

Result:
  Cluster 1: A, B, C, D, E, F (connected chain)
  Cluster 2: X, Y, Z (separate island)
```

---

## 2. Tag-Based Clustering

### Algorithm

Groups notes by shared tags. Simpler but effective when graph structure is sparse (few wikilinks).

```
Input: All notes with their tags
Output: Tag groups with 3+ notes

For each note:
  For each tag on the note:
    tag_clusters[tag] += note

Filter: only groups with >= 3 notes
```

### When to Use Tag Clustering

| Scenario | Recommended |
|----------|-------------|
| Vault has few wikilinks | Tag-based |
| Vault has rich wikilink network | Label propagation |
| Want strict topic groups | Tag-based |
| Want organic community structure | Label propagation |
| Quick analysis | Tag-based |

### Combining Both Approaches

For the most complete picture:

1. Run label propagation for structural clusters
2. Run tag clustering for semantic clusters
3. Merge overlapping groups
4. Report unique groups from each method

---

## 3. Cluster Topic Extraction

### Algorithm

Extracts a representative topic name from each cluster:

```
1. Collect keywords from all notes in the cluster (5 per note)
2. Aggregate and count keyword frequency
3. The most frequent keyword becomes the cluster topic
```

### Example

```
Cluster: [React Hooks, useState, useEffect, Component Lifecycle]
Keywords collected: react(3), hooks(3), state(2), component(2), lifecycle(1)
Topic: "react"
```

---

## 4. Centrality Metrics

### Degree Centrality

The simplest metric — count of direct connections (inlinks + outlinks).

```
degree(note) = count(inlinks) + count(outlinks)
```

High degree = hub note (well-connected).

### Closeness Centrality

Average shortest path length to all other notes.

```
closeness(note) = (N - 1) / sum(shortest_path(note, other))
```

High closeness = central position in the graph.

### Betweenness Centrality

How often a note appears on shortest paths between other notes.

```
betweenness(note) = sum(
  shortest_paths_through(note) / total_shortest_paths(A, B)
  for all pairs (A, B)
)
```

High betweenness = bridge between clusters.

### PageRank

Iterative importance score based on connection quality.

```
PR(note) = (1-d) + d * sum(PR(inlink) / out_degree(inlink))
```

- d = damping factor (typically 0.85)
- High PageRank = important note referenced by other important notes

---

## 5. Path Analysis

### BFS Shortest Path

```
1. Start BFS from note_A
2. For each visited node, record distance
3. Return distance when note_B is found
4. Max depth = 3 (configurable)
5. Return 999 if not found
```

### Knowledge Path Application

Finding the conceptual path between two notes helps:
- Identify bridging concepts
- Discover unexpected connections
- Understand knowledge structure depth

---

## References

- [Louvain Method](https://en.wikipedia.org/wiki/Louvain_method) - Original modularity optimization
- [Label Propagation](https://en.wikipedia.org/wiki/Label_propagation_algorithm) - Linear-time community detection
- [Network Centrality](https://en.wikipedia.org/wiki/Centrality) - Degree, closeness, betweenness
- [PageRank](https://en.wikipedia.org/wiki/PageRank) - Google's importance ranking

# Connect Analysis Algorithms

## Similarity Scoring System

### Score Composition (0-100)

| Dimension | Weight | Range | Method |
|-----------|--------|-------|--------|
| Tag overlap | 40% | 0-40 | Set intersection / union |
| Content similarity | 30% | 0-30 | Jaccard on keywords |
| Graph distance | 30% | 0-30 | BFS shortest path |

### Tag Overlap Algorithm

```
tag_score = shared_tags_count * 10 (max 40)

Example:
Note A tags: [go, concurrency, backend]
Note B tags: [go, testing, backend]

Shared: go, backend → count = 2
Score: 2 * 10 = 20
```

### Content Similarity (Jaccard)

```
keywords_A = extract_keywords(content_A, 5)
keywords_B = extract_keywords(content_B, 5)

intersection = keywords_A ∩ keywords_B
union = keywords_A ∪ keywords_B

jaccard = |intersection| / |union|
content_score = jaccard * 30
```

### Graph Distance

```
distance = BFS(note_A, note_B)

distance_score = 30 - (distance * 10)
if distance_score < 0: distance_score = 0

Distance mapping:
- 1 hop → 20 points
- 2 hops → 10 points
- 3 hops → 0 points
- Not found → 0 points
```

---

## Island Detection

### Definition

An "island" (knowledge orphan) is a note with fewer than 2 connections (inlinks + outlinks).

### Classification

| Connection count | Age | Classification | Action |
|-----------------|-----|---------------|--------|
| 0 | < 7 days | New note | Wait for connections |
| 0 | >= 7 days | Orphaned | Integrate or archive |
| 1 | < 7 days | New note | Wait |
| 1 | >= 7 days | Weak link | Strengthen connections |

### Detection Algorithm

```
1. BFS from target note (configurable depth)
2. For each note within distance:
   a. Count inlinks
   b. Count outlinks
   c. If total < threshold → island
3. Generate recommendation for each island
```

---

## Recommendation Engine

### Filtering Pipeline

```
Candidates (all found notes)
  → Remove already-connected notes
  → Calculate similarity score
  → Filter by threshold (>50)
  → Sort by score (descending)
  → Limit to max_recommendations
```

### Reason Generation Priority

1. **Shared tags** → "共享标签: #tag1 #tag2"
2. **Shared keywords** → "主题相关: keyword1 keyword2"
3. **Graph proximity** → "图谱邻近 (距离: N)"

---

## Performance Optimization

### Caching Strategy

```bash
# Cache connection data (5 minute TTL)
cache_dir="/tmp/obsidian-connection-cache"
cache_key() {
    echo "$cache_dir/$(echo "$note" | md5 | cut -d' ' -f1).cache"
}

get_cached_data() {
    local cache_file=$(cache_key "$note")
    if [ -f "$cache_file" ] && [ $(file_age_seconds "$cache_file") -lt 300 ]; then
        cat "$cache_file"
    else
        data=$(calculate_connections "$note")
        echo "$data" > "$cache_file"
        echo "$data"
    fi
}
```

### Incremental Analysis

```bash
# Only analyze recently modified notes
incremental_analysis() {
    local last_run=$1
    for note in $(obsidian list --modified-since="$last_run"); do
        analyze_and_recommend "$note"
    done
}
```

### Batch Operations

```bash
# Add connections in bulk
batch_add_connections() {
    local target="$1"
    local notes="$2"
    for note in ${notes//,/ }; do
        obsidian_append_to_note "$target" "\n- 相关: [[$note]]"
        obsidian_append_to_note "$note" "\n- 相关: [[$target]]"
    done
}
```

---

## Configuration

```bash
# Default settings
similarity_threshold=50    # Min score for recommendations
max_recommendations=10     # Max suggestions
island_threshold=2         # Connections below this = island
search_depth=2             # Graph BFS depth
exclude_paths="Templates/ Configs/ .trash/"
```

---

## Error Handling

| Scenario | Handling |
|----------|----------|
| Note not found | Show similar notes, suggest alternatives |
| Search timeout | Narrow scope, use precise queries |
| Empty vault | Skip analysis, show welcome guide |
| Circular references | Track visited nodes in BFS |

---

## References

- [Jaccard Index](https://en.wikipedia.org/wiki/Jaccard_index)
- [BFS Algorithm](https://en.wikipedia.org/wiki/Breadth-first_search)
- [Knowledge Graph Theory](https://en.wikipedia.org/wiki/Network_theory)

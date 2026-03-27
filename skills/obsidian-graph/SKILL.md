---
name: obsidian-graph
description: Obsidian 知识图谱分析工具，集群检测、连接强度分析、图谱可视化、演进追踪、孤岛整合。**主动使用场景**：用户说"知识图谱"、"图谱分析"、"连接强度"、"集群发现"、"图谱可视化"、"知识网络"、"孤岛整合"时**必须激活**。即使只说"分析图谱"、"画个图谱"也应使用此 skill。
---

# Obsidian 知识图谱分析

AI 驱动的知识图谱分析引擎，提供五大核心能力：
- **集群检测** - Louvain 近似社区发现 + 标签聚类
- **连接强度分析** - 四维评分体系 (0-100)
- **图谱可视化** - Mermaid 全局/焦点/集群图
- **演进追踪** - 快照 + 趋势分析
- **孤岛整合** - 检测 + 修复建议

---

## 使用场景

- 全面图谱健康检查
- 知识集群发现与命名
- 强/弱连接识别
- 图谱可视化展示
- 知识网络演进趋势
- 孤岛笔记整合

---

## 工作流

### Step 1: 集群检测

```bash
# 加载核心脚本
source ~/.claude/skills/obsidian-graph/scripts/graph-analyzer.sh

# 方法 A: 基于图结构的 Label Propagation (推荐)
clusters=$(detect_clusters "$(obsidian list)")

# 方法 B: 基于标签的集群检测
tag_clusters=$(detect_tag_clusters)
```

**示例输出：**

```
Cluster 1 (react): React Hooks, useState, useEffect, State Management, Component Design
Cluster 2 (go): Concurrency, Channels, Error Handling, Testing, Performance Tuning
Cluster 3 (methodology): GTD, Zettelkasten, PARA Method, Knowledge Management

Detected 8 clusters (5 structural + 3 tag-only)
```

---

### Step 2: 连接强度分析

```bash
# 计算两笔记间的连接强度 (0-100)
strength=$(calculate_connection_strength "React Hooks" "State Management")

# 找出所有强连接 (>=70)
strong=$(identify_strong_connections "React Hooks" 70 10)
```

**评分体系：**

| 维度 | 权重 | 方法 |
|------|------|------|
| 直接连接 | +30 | wikilink 存在 |
| 共享标签 | +25 (max) | 每个共享标签 +5 |
| 内容相似度 | +25 (max) | Jaccard on keywords |
| 图谱距离 | +20/+10/+5 | BFS 距离 1/2/3 |

**示例输出：**

```
| Score | Note | Reason |
|-------|------|--------|
| 95 | [[State Management]] | Shared tags: #react #state |
| 88 | [[useEffect]] | Shared keywords: react, hooks |
| 72 | [[Performance]] | Graph proximity (distance: 1) |
```

---

### Step 3: 图谱可视化

```bash
# 全局知识图谱 (Top 50 节点)
generate_mermaid_graph 50 TD

# 焦点图谱 (以某笔记为中心)
generate_ego_graph "React Hooks" 2

# 集群图谱 (显示内部/外部连接)
generate_cluster_graph "$cluster_notes" "Frontend Cluster"
```

**Mermaid 示例 (Ego Graph)：**

```mermaid
graph TD
    React_Hooks[["React Hooks"]<br/>center]
    React_Hooks ==>|95| useState
    React_Hooks ==>|88| useEffect
    React_Hooks -->|65| State_Management
    React_Hooks -.->|30| Error_Handling

    classDef center fill:#f96,stroke:#333,stroke-width:4px
    classDef strong fill:#9f9,stroke:#333
    classDef weak fill:#ccc,stroke:#333
    class React_Hooks center
```

**边样式：** `==>` 强连接(>=70) | `-->` 中连接(40-69) | `-.->` 弱连接(<40)

---

### Step 4: 演进追踪

```bash
# 保存每日快照
save_graph_snapshot

# 查看演进趋势 (过去 30 天)
track_evolution 30
```

**示例输出：**

```
| Metric | 2026-02-28 | 2026-03-28 | Change |
|--------|------------|------------|--------|
| Notes | 220 | 234 | +6% |
| Connections | 544 | 567 | +4% |
| Islands | 15 | 12 | -20% |
```

趋势图使用 `xychart-beta` 渲染（见 references/visualization-templates.md）。

---

### Step 5: 孤岛整合

```bash
# 检测孤岛并生成整合建议
detect_and_suggest_integrations
```

**示例输出：**

```
Found 12 island notes (connections < 2):

| Note | Connections | Age | Suggestion |
|------|-------------|-----|------------|
| [[Old Project Notes]] | 0 | 90d | Archive |
| [[Quick Idea]] | 0 | 5d | Connect to related notes |
| [[Test Data]] | 1 | 30d | Strengthen existing links |
```

---

## 示例用法

### 场景 1: 全面图谱分析

```
用户: 分析知识图谱

Bot:
Graph Analysis Report

## Overview
- Notes: 234 | Connections: 567 | Avg degree: 2.4
- Islands: 12 (need attention) | Clusters: 8

## Top 5 Clusters
1. #tech/frontend (45 notes) - Core: React Hooks, State Management
2. #tech/go (38 notes) - Core: Concurrency, Error Handling
3. #methodology (25 notes) - Core: GTD, Zettelkasten

## Top 10 Strong Connections
| Pair | Strength | Reason |
| React Hooks ↔ State Management | 95 | 5 shared tags + direct link |

## Optimization
- [ ] Integrate 12 island notes
- [ ] Strengthen frontend ↔ go cluster (only 3 links)

Full report saved: Configs/graph-report-2026-03-28.md
```

### 场景 2: 集群分析

```
用户: 分析"前端"集群

Bot:
Cluster Analysis: #tech/frontend
- Notes: 45 | Internal links: 67 | External links: 12
- Hub notes: React Hooks (12), State Management (10)

[Mermaid cluster graph showing internal network]

Suggestions:
1. Add: Component Design ↔ Performance
2. Add: Testing ↔ React Hooks
3. Strengthen external link to #tech/go cluster
```

### 场景 3: 图谱演进

```
用户: 查看图谱演进

Bot:
Graph Evolution (30 days)
- Notes: 220 → 234 (+6.4%)
- Connections: 544 → 567 (+4.2%)
- Islands: 15 → 12 (-20%)

Highlights:
- Connection density improved 14%
- 2 new clusters emerged (AI, Testing)

[Mermaid xychart trend graphs]
```

---

## 配置选项

```bash
# Graph analysis defaults
GRAPH_MAX_NODES=50            # Max nodes in visualization
GRAPH_CLUSTER_MIN_SIZE=3      # Min nodes for significant cluster
GRAPH_CONNECTION_THRESHOLD=70 # Strong connection threshold
GRAPH_SNAPSHOT_DIR="Configs/graph-snapshots"

# Exclude paths from analysis
exclude_paths="Templates/ Configs/ .trash/"
```

---

## 定期维护

### 每周

```bash
save_graph_snapshot
detect_and_suggest_integrations > Configs/islands-report.txt
detect_clusters "$(obsidian list)" > Configs/current-clusters.txt
```

### 每月

```bash
generate_mermaid_graph 50 TD > Configs/global-graph.md
track_evolution 90 > Configs/evolution-report.md
```

---

## 参考资源

**算法详解：**
- [[cluster-algorithms]] - Louvain 近似、Label Propagation、中心性指标
- [[visualization-templates]] - Mermaid 模板、配色方案、性能指南

**共享工具：**
- [[yaml-best-practices]] - YAML 属性格式规范
- [[para-zettelkasten-method]] - 知识管理方法

**外部资源：**
- [Obsidian Graph View](https://help.obsidian.md/Graph+view)
- [Louvain Community Detection](https://arxiv.org/abs/0803.0476)
- [Network Science Book](https://networksciencebook.com/)

---

**版本：** 2.0.0 (2026-03-28)
**依赖：** obsidian-skills-shared (共享库)

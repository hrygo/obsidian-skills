---
name: obsidian-connect
description: 分析 Obsidian 笔记间的知识关联，发现隐含连接、识别知识孤岛、生成关联报告。**主动使用场景**：用户说"分析关联"、"找相关"、"知识连接"、"关联分析"、"相关笔记"、"孤岛检测"时**必须激活**。即使只说"这个笔记和什么有关"、"帮我找相关"也应该使用此 skill。
---

# Obsidian 知识关联分析

深度分析笔记间的知识关联，自动完成：
- ✅ 多维度相似度计算（标签/内容/图谱距离）
- ✅ 推荐新连接（带理由）
- ✅ 知识孤岛检测
- ✅ 生成关联分析报告

## 使用场景

- 发现与当前笔记相关的其他笔记
- 建立知识网络，消除孤岛
- 优化知识图谱连接密度
- 主题关联分析

---

## 工作流

### Step 1: 分析目标笔记

```bash
# 加载共享库
source ~/.claude/skills/obsidian-skills-shared/scripts/common/utils.sh
source ~/.claude/skills/obsidian-skills-shared/scripts/common/obsidian-helpers.sh

# 提取笔记特征
keywords=$(extract_keywords "$content" 10)
tags=$(obsidian_get_property "$target_note" "tags")
content=$(obsidian_read_note "$target_note")

# 统计当前连接
inlinks=$(obsidian_get_backlinks "$target_note" | wc -l)
outlinks=$(extract_wikilinks "$content" | wc -l)
```

---

### Step 2: 多维度搜索

#### 2.1 标签相似度 (50%)

```bash
for tag in $tags; do
    similar_notes+=$(obsidian_search "tag:#$tag" 10)
done
```

#### 2.2 内容相似度 (30%)

```bash
for keyword in $keywords; do
    related+=$(obsidian_search "$keyword" 5)
done
```

#### 2.3 图谱邻近度 (20%)

```bash
# 二度连接（朋友的朋友）
for link in $outlinks; do
    second_degree+=$(obsidian_get_backlinks "$link")
done
```

---

### Step 3: 计算相似度分数

**评分体系 (0-100)：**

| 维度 | 权重 | 范围 | 方法 |
|------|------|------|------|
| 标签重合度 | 40% | 0-40 | Set intersection |
| 内容相似度 | 30% | 0-30 | Jaccard on keywords |
| 图谱距离 | 30% | 0-30 | BFS shortest path |

```bash
total_score = tag_score + content_score + distance_score
```

**距离分数映射：**
- 1 hop → 20 分
- 2 hops → 10 分
- 3 hops → 0 分

---

### Step 4: 生成推荐

```bash
# 过滤已连接的笔记，只推荐高分（>50）的
for candidate in $candidates; do
    if ! is_already_connected "$target" "$candidate"; then
        score=$(calculate_similarity "$target" "$candidate")
        if [ $score -gt 50 ]; then
            reason=$(generate_reason "$target" "$candidate")
            echo "| $score | [[$candidate]] | $reason |"
        fi
    fi
done | sort -t'|' -k2 -rn | head -10
```

**推荐理由优先级：**
1. 共享标签 → "共享标签: #tag1 #tag2"
2. 共享关键词 → "主题相关: keyword1 keyword2"
3. 图谱邻近 → "图谱邻近 (距离: N)"

---

### Step 5: 知识孤岛检测

```bash
# 孤岛定义：连接数 < 2
for note in $(get_notes_within_distance "$target" 2); do
    total=$(count_connections "$note")
    if [ $total -lt 2 ]; then
        age=$(get_note_age "$note")
        if [ $age -lt 7 ]; then
            reason="新笔记 (待连接)"
        else
            reason="孤立笔记 (需整合)"
        fi
        echo "| [[$note]] | $total | ${age}天 | $reason |"
    fi
done
```

---

### Step 6: 生成报告

```markdown
📊 关联分析报告: [[目标笔记]]

## 基本信息
- 入链: 5 条 | 出链: 3 条 | 总连接: 8 条

## 💡 推荐新连接

| 相似度 | 笔记 | 推荐理由 |
|--------|------|---------|
| 87% | [[Vue Composition API]] | 共享标签: #状态管理 #响应式 |
| 75% | [[状态管理对比]] | 主题相关: React, Hooks |
| 68% | [[React 性能优化]] | 图谱邻近 (距离: 2) |

## 🏝️ 知识孤岛 (附近)

| 笔记 | 连接数 | 年龄 | 建议 |
|------|--------|------|------|
| [[useReducer 详解]] | 0 | 15天 | 孤立笔记 (需整合) |

## 📈 优化建议

### 立即行动
1. 添加连接: [[Vue Composition API]] (高相似度)
2. 修复孤岛: [[useReducer 详解]] → 关联状态管理系列
```

---

## 示例用法

### 场景 1: 分析单个笔记

```
用户: 分析 [[React Hooks]] 的关联

Bot:
📊 关联分析: [[React Hooks]]
🔗 当前连接: 8 条 (入链 5, 出链 3)

💡 推荐新连接:
1. [[Vue Composition API]] (87%) - 共享标签: #状态管理
2. [[状态管理对比]] (75%) - 主题相关: React, Hooks
3. [[React 性能优化]] (68%) - 图谱邻近

🏝️ 发现孤岛:
- [[useReducer 详解]] - 无连接，建议整合

是否添加推荐的连接? (全选/部分/跳过)
```

### 场景 2: 批量孤岛检测

```
用户: 检测整个 vault 的知识孤岛

Bot:
🏝️ 知识孤岛报告 (扫描 234 个笔记)

## 孤岛笔记 (12 个)
| 笔记 | 连接数 | 年龄 | 建议 |
|------|--------|------|------|
| [[旧项目总结]] | 0 | 90天 | 归档或删除 |
| [[useReducer 详解]] | 0 | 15天 | 连接到状态管理系列 |

## 修复建议
1. [[useReducer 详解]] → 添加到 [[状态管理]] 系列
2. [[GraphQL 入门]] → 关联 [[API 设计]]
```

### 场景 3: 主题关联分析

```
用户: 分析 "状态管理" 主题的所有笔记关联

Bot:
📊 主题关联分析: "状态管理"

## 笔记集群 (8 个)
连接密度: 3.2 条/笔记
最强连接: [[React Hooks]] ↔ [[useState]]
最弱连接: [[useReducer 详解]] (孤立)

## 推荐优化
1. 创建中心笔记: "状态管理全景图"
2. 补充缺失连接: [[useReducer]] ↔ [[Context API]]
```

---

## Dataview 集成

### 嵌入关联查询

```markdown
## 相关笔记

\`\`\`dataview
TABLE
  file.tags as "标签",
  file.ctime as "创建时间",
  length(file.inlinks) as "入链数"
WHERE contains(file.tags, this.file.tags[0])
  AND file.name != this.file.name
SORT length(file.inlinks) DESC
LIMIT 10
\`\`\`
```

---

## 配置选项

```bash
# 相似度阈值
similarity_threshold=50    # 低于此分数不推荐
max_recommendations=10     # 最大推荐数量
island_threshold=2         # 连接数低于此值为孤岛
search_depth=2             # 图谱 BFS 深度

# 排除路径
exclude_paths="Templates/ Configs/ .trash/"
```

---

## 性能优化

### 缓存策略

```bash
# 缓存连接数据 (5 分钟 TTL)
cache_dir="/tmp/obsidian-connection-cache"
if [ $(file_age_seconds "$cache_file") -lt 300 ]; then
    cat "$cache_file"
fi
```

### 增量分析

```bash
# 只分析最近修改的笔记
for note in $(obsidian list --modified-since="$last_run"); do
    analyze_and_recommend "$note"
done
```

### 批量操作

```bash
# 批量添加双向连接
for note in ${notes//,/ }; do
    obsidian_append_to_note "$target" "\n- 相关: [[$note]]"
    obsidian_append_to_note "$note" "\n- 相关: [[$target]]"
done
```

---

## 参考资源

**算法细节：**
- [[algorithm-details]] - 评分算法、孤岛检测、BFS 实现

**共享工具：**
- [[yaml-best-practices]] - YAML 属性格式规范
- [[para-zettelkasten-method]] - 知识管理方法

**外部资源：**
- [Jaccard Index](https://en.wikipedia.org/wiki/Jaccard_index)
- [Obsidian Graph Analysis](https://help.obsidian.md/Plugins/Graph+analysis)
- [Dataview 查询语法](https://blacksmithgu.github.io/obsidian-dataview/)

---

**版本：** 2.0.0 (2026-03-27)
**依赖：** obsidian-skills-shared (共享库)

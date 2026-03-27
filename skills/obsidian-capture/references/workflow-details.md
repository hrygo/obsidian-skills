# Obsidian Capture - Detailed Workflow

## 完整工作流程

### Step 1: 内容分析

#### 1.1 关键词提取（TF-IDF 近似）

```bash
extract_keywords() {
    local text="$1"
    local count="${2:-5}"

    # 方法 1: 去除停用词
    echo "$text" | grep -oE '\b[a-zA-Z\u4e00-\u9fa5]{3,}\b' | \
        grep -vEw '(的|了|是|在|和|有|这|那|我|你|他|她|它)' | \
        sort | uniq -c | sort -rn | head -n "$count" | awk '{print $2}'
}
```

#### 1.2 内容类型检测

| 关键词模式 | 内容类型 | 建议位置 |
|-----------|---------|---------|
| 项目, project, 任务, TODO | project | 1-Projects/ |
| 学习, 研究, 笔记, learn | knowledge | Zettelkasten/Fleeting-Notes/ |
| 资源, 参考, 链接, URL | resource | 3-Resources/ |
| 会议, meeting, 讨论 | meeting | 1-Projects/Meetings/ |
| 临时, temp, 测试 | trash | 删除或归档 |

---

### Step 2: 智能推荐算法

#### 2.1 标签推荐

**算法流程：**

```
1. 提取关键词 → ["AI", "Obsidian", "知识图谱"]
2. 匹配历史标签 (缓存 24 小时)
   - "AI" → "#灵感/AI" (匹配 85%)
   - "Obsidian" → "#技术/Obsidian" (匹配 100%)
   - "知识图谱" → "#技术/Obsidian/图谱" (匹配 70%)
3. 添加默认标签 (基于内容类型)
   - project → "#待处理"
   - knowledge → "#灵感"
4. 去重并返回 → "#灵感/AI,#技术/Obsidian,#待处理"
```

**性能优化：**

```bash
# 缓存历史标签 (1 天刷新)
cache_file="/tmp/obsidian-tags-cache.txt"
if [ $(file_age_days "$cache_file") -gt 1 ]; then
    obsidian_get_all_tags 100 > "$cache_file"
fi
```

---

#### 2.2 关联笔记推荐

**搜索策略：**

1. **全文搜索** (优先级: 高)
   ```bash
   obsidian search query="$keyword1 OR $keyword2" limit=5
   ```

2. **标签搜索** (优先级: 中)
   ```bash
   obsidian search query="tag:#$tag" limit=3
   ```

3. **图距离搜索** (优先级: 低)
   ```bash
   # 查找二度连接（朋友的朋友）
   second_degree_connections "$note"
   ```

**排序算法：**

```
相关度分数 = (关键词匹配数 * 20) + (标签匹配数 * 15) + (图距离 * 10)
```

---

### Step 3: PARA 位置建议

#### PARA 方法映射

| 内容类型 | PARA 位置 | 理由 |
|---------|----------|------|
| **新想法** | 0-Inbox/ | 快速捕获，稍后整理 |
| **瞬时笔记** | Zettelkasten/Fleeting-Notes/ | 临时想法，需加工 |
| **技术发现** | 3-Resources/技术栈/ | 参考资料积累 |
| **项目相关** | 1-Projects/[项目名]/ | 活跃项目资料 |
| **会议记录** | 1-Projects/Meetings/ | 项目相关会议 |
| **归档内容** | 4-Archives/ | 不再活跃 |

---

### Step 4: 内容增强

#### 4.1 URL 检测与元数据提取

```bash
if contains_url "$content"; then
    # 提取 URL
    url=$(echo "$content" | grep -oE 'https?://[^ ]+')

    # 获取元数据 (使用 defuddle 或 reader-mode)
    metadata=$(defuddle "$url")

    # 增强内容
    content+="\n\n## 来源\n"
    content+="- URL: $url\n"
    content+="- 标题: ${metadata[title]}\n"
    content+="- 描述: ${metadata[description]}\n"
fi
```

**支持的元数据：**
- 标题
- 描述
- 作者
- 发布日期
- 关键图片

---

#### 4.2 代码检测与语法高亮

```bash
if contains_code "$content" && ! has_fence "$content"; then
    language=$(detect_language "$content")

    # 添加代码围栏
    content="\`\`\`$language\n$content\n\`\`\`"
fi
```

**语言检测规则：**

| 关键词 | 语言 |
|-------|------|
| func, go, goroutine, channel | go |
| def, import, python | python |
| function, const, let, => | typescript |
| SELECT, FROM, WHERE | sql |
| package, class, public | java |

---

#### 4.3 任务检测

```bash
if contains_task "$content"; then
    # 转换为 Tasks 插件格式
    content=$(echo "$content" | sed 's/TODO: /- [ ] /g')
    content+=" #task 📅 $(date +%Y-%m-%d)"
fi
```

---

## 性能优化策略

### 1. 批量操作

**避免多次 CLI 调用：**

```bash
# ❌ 低效: 3 次 CLI 调用
obsidian property:set name="tags" value="..." file="$note"
obsidian property:set name="created" value="..." file="$note"
obsidian property:set name="type" value="..." file="$note"

# ✅ 高效: 创建时设置所有属性
obsidian create \
  name="$note_name" \
  content="$content" \
  --property tags="$tags" \
  --property created="$created" \
  --property type="fleeting-note" \
  silent
```

---

### 2. 缓存策略

**缓存历史标签：**

```bash
cache_file="/tmp/obsidian-tags-cache.txt"

get_cached_tags() {
    if [ ! -f "$cache_file" ] || [ $(file_age_days "$cache_file") -gt 1 ]; then
        obsidian_get_all_tags 100 > "$cache_file"
    fi
    cat "$cache_file"
}
```

**缓存关联笔记索引：**

```bash
index_file="/tmp/obsidian-notes-index.json"

rebuild_index() {
    obsidian_list_notes | jq -R -s 'split("\n") | map(select(length > 0))' > "$index_file"
}
```

---

### 3. 增量分析

**只分析最近修改的笔记：**

```bash
incremental_recommend() {
    local last_run="/tmp/last-capture-run.timestamp"
    local modified_since=$(cat "$last_run" 2>/dev/null || date -Iseconds -d "-1 day")

    for note in $(obsidian list --modified-since="$modified_since"); do
        recommend_tags "$note"
    done

    date -Iseconds > "$last_run"
}
```

---

## 错误处理

### Obsidian 未运行

```bash
if ! obsidian_is_running; then
    echo "❌ Obsidian 未运行"
    echo "请先打开 Obsidian: open -a Obsidian"
    exit 1
fi
```

---

### 笔记已存在

```bash
if obsidian_note_exists "$note_name"; then
    echo "⚠️ 笔记已存在: $note_name"

    options=("覆盖 (overwrite)" "重命名" "追加内容")
    choice=$(select_option "选择操作:" "${options[@]}")

    case $choice in
        "覆盖 (overwrite)")
            obsidian_create_note "$note_name" "$content" "0-Inbox/" true --overwrite
            ;;
        "重命名")
            note_name="${note_name}-$(date +%s)"
            obsidian_create_note "$note_name" "$content" "0-Inbox/" true
            ;;
        "追加内容")
            obsidian_append_to_note "$note_name" "\n\n---\n\n$content"
            ;;
    esac
fi
```

---

## 高级配置

### 自定义标签规则

创建 `~/.config/obsidian-capture/tag-rules.yaml`：

```yaml
rules:
  - keywords: ["AI", "人工智能", "机器学习"]
    tags: ["技术/AI", "灵感"]
    priority: high

  - keywords: ["Go", "golang", "并发"]
    tags: ["技术/Go"]
    priority: medium

  - keywords: ["项目", "project"]
    tags: ["待处理"]
    suggest_path: "1-Projects/"
```

---

### 自动化工作流

**每周自动清理 Inbox：**

```bash
# 每周日 20:00 执行
0 20 * * 0 /path/to/obsidian-capture/scripts/cleanup-inbox.sh
```

**cleanup-inbox.sh:**

```bash
#!/bin/bash
for note in $(obsidian_list_notes "0-Inbox/"); do
    age=$(file_age_days "$note")

    if [ $age -gt 7 ]; then
        # 分析并建议移动位置
        analysis=$(analyze_content "$(obsidian_read_note "$note")")
        note_type=$(echo "$analysis" | jq -r '.type')
        target=$(suggest_para_location "$note_type")

        echo "移动 $note → $target"
        obsidian_move_note "$note" "$target"
    fi
done
```

---

## 集成其他 Skills

### 与 obsidian-connect 集成

```bash
# 捕获后自动分析关联
obsidian_quick_capture "$content"
obsidian-connect analyze "$note_name"
```

### 与 obsidian-til 集成

```bash
# 如果检测到技术发现，转换为 TIL
if [ "$note_type" = "knowledge" ] && [ "$content_language" != "text" ]; then
    obsidian-til create "$content"
fi
```

---

## 参考资料

- [PARA Method](https://fortelabs.com/blog/para-method/)
- [Zettelkasten Introduction](https://zettelkasten.de/introduction/)
- [Obsidian CLI Documentation](https://help.obsidian.md/cli)
- [Tasks Plugin Syntax](https://publish.obsidian.md/tasks/)

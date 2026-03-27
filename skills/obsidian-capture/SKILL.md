---
name: obsidian-capture
description: 快速捕获灵感、想法、笔记到 Obsidian。**主动使用场景**：用户说"记录"、"捕获"、"灵感"、"想法"、"快速记录"、"note"、"capture"、"想法"、"idea"、"临时"、"快速保存"时**必须激活**。即使只说"记一下"、"写下来"也应该使用此 skill。自动提取关键词、推荐标签、关联笔记，支持 URL/代码/任务自动检测。
---

# Obsidian 快速捕获

快速捕获灵感和想法到 Obsidian，自动完成：
- ✅ 提取关键词 (TF-IDF 近似算法)
- ✅ 推荐标签 (基于历史 + 内容分析)
- ✅ 推荐关联笔记 (多维度搜索)
- ✅ 建议存放位置 (PARA 方法)
- ✅ 自动检测 URL/代码/任务并增强

## 使用场景

- 随时记录灵感、想法
- 快速捕获会议要点
- 技术发现速记
- URL/文章快速保存
- 代码片段收集

## 工作流

### Step 1: 分析内容

```bash
# 加载共享库
source ~/.claude/skills/obsidian-skills-shared/scripts/common/utils.sh
source ~/.claude/skills/obsidian-skills-shared/scripts/common/obsidian-helpers.sh

# 分析用户输入
keywords=$(extract_keywords "$USER_CONTENT" 5)
note_type=$(classify_note "$USER_CONTENT")  # project/knowledge/resource/meeting
language=$(detect_language "$USER_CONTENT")  # 检测编程语言
```

### Step 2: 创建笔记

```bash
# 生成笔记名称
note_name="灵感-$(date +%Y%m%d-%H%M)"

# 增强 content (URL/代码/任务检测)
enhanced_content=$(enhance_urls "$USER_CONTENT")
enhanced_content=$(enhance_code "$enhanced_content")
enhanced_content=$(enhance_tasks "$enhanced_content")

# 创建笔记
obsidian_ensure_running || exit 1
obsidian_create_note "$note_name" "$enhanced_content" "0-Inbox/" true

# 设置基础属性
obsidian_set_property "$note_name" "created" "$(timestamp_now)" "date"
obsidian_set_property "$note_name" "type" "fleeting-note" "string"
```

### Step 3: 智能推荐

#### 3.1 推荐标签

```bash
# 推荐标签 (历史 + 内容分析)
recommended_tags=$(recommend_tags "$USER_CONTENT" "$keywords")

# 示例输出: "灵感/AI,技术/Obsidian,待处理"
```

**标签推荐算法：**

1. **关键词匹配历史标签** (权重 50%)
   ```bash
   # 从缓存的历史标签中匹配
   historical_tags=$(get_cached_tags)
   matched_tags=$(match_keywords_to_tags "$keywords" "$historical_tags")
   ```

2. **内容类型默认标签** (权重 30%)
   ```bash
   case $note_type in
       project) default_tags="待处理" ;;
       knowledge) default_tags="灵感" ;;
       resource) default_tags="资源" ;;
       meeting) default_tags="会议" ;;
   esac
   ```

3. **标签层级优化** (权重 20%)
   ```bash
   # 推荐层级标签: #技术/Obsidian 而非 #obsidian
   hierarchical_tags=$(suggest_hierarchical_tags "$keywords")
   ```

#### 3.2 推荐关联笔记

```bash
# 多维度搜索相关笔记
related_notes=$(find_related_notes "$USER_CONTENT" "$keywords" 5)

# 返回 Top 5
# 示例: "知识图谱分析方法,Obsidian 插件开发,AI 辅助知识管理"
```

**搜索策略：**

| 维度 | 权重 | 方法 |
|------|------|------|
| **全文搜索** | 50% | `obsidian search query="$keyword1 OR $keyword2"` |
| **标签搜索** | 30% | `obsidian search query="tag:#$tag"` |
| **图距离** | 20% | 二度连接（朋友的朋友） |

#### 3.3 建议存放位置

基于 PARA 方法建议：

| 内容类型 | 建议位置 | 理由 |
|---------|---------|------|
| **新想法** | 0-Inbox/ | 快速捕获，稍后整理 |
| **瞬时笔记** | Zettelkasten/Fleeting-Notes/ | 临时想法，需加工 |
| **技术发现** | 3-Resources/技术栈/ | 参考资料积累 |
| **项目相关** | 1-Projects/[项目名]/ | 活跃项目资料 |
| **会议记录** | 1-Projects/Meetings/ | 项目相关会议 |

```bash
suggested_path=$(suggest_para_location "$note_type")
```

### Step 4: 用户确认

**交互示例：**

```
✅ 已创建笔记: 灵感-20260327-2145
📍 当前位置: 0-Inbox/

📊 分析结果:
- 关键词: AI, Obsidian, 知识图谱
- 内容类型: 技术灵感
- 编程语言: 未检测到

🏷️ 推荐标签:
#灵感/AI #技术/Obsidian #待处理

🔗 推荐关联 (5 个):
• [[知识图谱分析方法]]
• [[Obsidian 插件开发]]
• [[AI 辅助知识管理]]
• [[Zettelkasten 实践]]
• [[知识管理系统]]

📂 建议位置:
→ Zettelkasten/Fleeting-Notes/ (作为瞬时笔记加工)

是否应用建议？
1. ✅ 全部应用
2. 🏷️ 只应用标签
3. 🔗 只添加关联
4. 📂 只移动位置
5. ✏️ 自定义
6. ⏭️ 跳过
```

### Step 5: 执行操作

```bash
case $user_choice in
    "全部应用")
        # 设置标签 (YAML list 格式)
        obsidian_set_property "$note_name" "tags" "$recommended_tags" "list"

        # 添加关联
        for note in ${related_notes//,/ }; do
            obsidian_append_to_note "$note_name" "\n- 相关: [[$note]]"
        done

        # 移动笔记
        obsidian_move_note "$note_name" "$suggested_path"
        ;;

    "只应用标签")
        obsidian_set_property "$note_name" "tags" "$recommended_tags" "list"
        ;;

    "只添加关联")
        for note in ${related_notes//,/ }; do
            obsidian_append_to_note "$note_name" "\n- 相关: [[$note]]"
        done
        ;;

    "自定义")
        # 交互式编辑标签和关联
        custom_tags=$(ask_user "输入标签 (逗号分隔): ")
        obsidian_set_property "$note_name" "tags" "$custom_tags" "list"
        ;;

    "跳过")
        echo "笔记已创建，未添加额外信息"
        ;;
esac
```

---

## 内容增强

### URL 检测与元数据提取

```bash
if echo "$USER_CONTENT" | grep -qE 'https?://'; then
    # 提取 URL
    url=$(echo "$USER_CONTENT" | grep -oE 'https?://[^ ]+')

    # 获取元数据 (使用 defuddle 或 reader-mode)
    metadata=$(defuddle "$url")

    # 添加到内容
    enhanced_content+="\n\n## 来源\n"
    enhanced_content+="- URL: $url\n"
    enhanced_content+="- 标题: ${metadata[title]}\n"
    enhanced_content+="- 描述: ${metadata[description]}\n"
fi
```

### 代码检测与语法高亮

```bash
if ! echo "$USER_CONTENT" | grep -q '```'; then
    language=$(detect_language "$USER_CONTENT")

    if [ "$language" != "text" ]; then
        enhanced_content="\`\`\`$language\n$USER_CONTENT\n\`\`\`"
    fi
fi
```

### 任务检测

```bash
if echo "$USER_CONTENT" | grep -qiE 'TODO|待办|任务'; then
    enhanced_content=$(echo "$USER_CONTENT" | sed 's/TODO: /- [ ] /g')
    enhanced_content+=" #task 📅 $(date +%Y-%m-%d)"
fi
```

---

## 示例用法

### 场景 1: 快速捕获灵感

```
用户: 记录一个想法: 用 AI 自动分析 Obsidian 图谱发现知识孤岛

Bot (调用 skill):
[执行 Step 1-5]

✅ 已创建笔记: 灵感-20260327-2145
📊 分析结果:
- 关键词: AI, Obsidian, 知识图谱, 知识孤岛
- 建议标签: #灵感/AI #技术/Obsidian #待处理
- 关联笔记: [[知识图谱分析方法]] [[Obsidian 插件开发]]
- 建议位置: Zettelkasten/Fleeting-Notes/

是否应用建议? [1-6]
```

### 场景 2: 技术发现 + URL

```
用户: 记录: Go 1.26 新增了 sync.WaitGroup.WaitTimeout 方法
      参考: https://go.dev/doc/go1.26

Bot:
✅ 已提取网页内容
✅ 已创建笔记: 灵感-20260327-2150
📊 分析结果:
- 关键词: Go 1.26, WaitTimeout, sync.WaitGroup
- 内容类型: 技术发现
- 编程语言: Go
- 建议标签: #技术/Go #并发 #新特性
- 关联笔记: [[Go 并发模式]] [[sync.WaitGroup 源码]]
- 建议位置: 3-Resources/TIL/ (作为 TIL 笔记)

📝 内容已增强:
- 添加了 URL 元数据
- 检测到 Go 代码，已添加语法高亮

是否转换为 TIL 格式? (是/否)
```

### 场景 3: 会议要点

```
用户: 记录会议: 产品迭代会 - 决定下周发布 v2.0

Bot:
✅ 已创建笔记: 会议-20260327-产品迭代会
📊 分析结果:
- 关键词: 产品迭代, 发布, v2.0
- 内容类型: 会议记录
- 建议标签: #会议/产品 #项目/v2.0
- 关联笔记: [[产品路线图]] [[v2.0 发布计划]]
- 建议位置: 1-Projects/产品迭代/

是否应用建议?
```

---

## 性能优化

### 批量操作

```bash
# ✅ 高效: 创建时设置所有属性
obsidian create \
  name="$note_name" \
  content="$content" \
  --property tags="$tags" \
  --property created="$created" \
  --property type="fleeting-note" \
  silent

# ❌ 低效: 3 次 CLI 调用
obsidian property:set name="tags" value="..." file="$note"
obsidian property:set name="created" value="..." file="$note"
obsidian property:set name="type" value="..." file="$note"
```

### 缓存策略

```bash
# 缓存历史标签 (1 天刷新)
cache_file="/tmp/obsidian-tags-cache.txt"
if [ $(file_age_days "$cache_file") -gt 1 ]; then
    obsidian_get_all_tags 100 > "$cache_file"
fi
```

---

## 配置选项

### 默认位置映射

编辑 skill 文件中的 `suggest_para_location()` 函数。

### 自动化行为

```bash
# 默认行为
auto_tags=true        # 自动推荐标签
auto_related=true     # 自动推荐关联
suggest_path=true     # 建议存放位置
silent=false          # 静默模式（不显示推荐）
```

---

## 参考资源

**详细工作流和算法：**
- [[workflow-details]] - 完整工作流、算法细节、性能优化

**最佳实践：**
- [[yaml-best-practices]] - YAML 属性格式规范
- [[para-zettelkasten-method]] - PARA + Zettelkasten 知识管理方法

**外部资源：**
- [Obsidian CLI 文档](https://help.obsidian.md/cli)
- [PARA Method](https://fortelabs.com/blog/para-method/)
- [Zettelkasten 介绍](https://zettelkasten.de/introduction/)

---

**版本：** 2.0.0 (2026-03-27)
**依赖：** obsidian-skills-shared (共享库)

---
name: obsidian-til
description: 管理 TIL (Today I Learned) 笔记。**主动使用场景**：用户说"TIL"、"Today I Learned"、"今天学到了"、"技术笔记"、"学到了"时**必须激活**。自动检测编程语言、推断分类、关联相关 TIL、生成统计报告。支持代码高亮、模板生成、知识沉淀。
---

# Obsidian TIL Manager

管理 Today I Learned 笔记，自动完成：
- ✅ 检测编程语言（Go, Python, TypeScript, Rust, SQL, Bash）
- ✅ 推断分类（backend, frontend, devops, database, systems）
- ✅ 生成标准 TIL 模板
- ✅ 关联相关 TIL 笔记
- ✅ 生成统计报告和索引

## 使用场景

- 记录技术学习心得
- 保存代码片段和最佳实践
- 建立个人技术知识库
- 定期回顾技术成长

---

## 工作流

### Step 1: 分析内容

```bash
# 加载共享库
source ~/.claude/skills/obsidian-skills-shared/scripts/common/utils.sh
source ~/.claude/skills/obsidian-skills-shared/scripts/common/obsidian-helpers.sh

# 检测语言
language=$(detect_language "$USER_CONTENT")

# 提取主题
topic=$(extract_topic "$USER_CONTENT")

# 推断分类
category=$(infer_category "$USER_CONTENT" "$language")
```

**语言检测规则：**

| 关键词 | 语言 |
|-------|------|
| func, package, import, goroutine, channel | go |
| def, import, from, python, self | python |
| function, const, let, =>, async, interface | typescript |
| fn, let, mut, pub, struct, impl | rust |
| SELECT, FROM, WHERE, INSERT, UPDATE | sql |
| #!/bin/bash, echo, export, source | bash |

**分类推断逻辑：**

```bash
# 基于语言
case $language in
    go) category="backend" ;;
    python) category="data-science" ;;
    typescript|javascript) category="frontend" ;;
    rust) category="systems" ;;
    sql) category="database" ;;
    bash) category="devops" ;;
esac

# 基于内容关键词
if echo "$content" | grep -qiE "性能|performance|优化|optimize"; then
    category="performance"
fi
```

---

### Step 2: 创建 TIL 笔记

```bash
# 生成笔记名称
slug=$(slugify "$topic")
note_name="TIL-$(date +%Y-%m-%d)-$slug"

# 生成完整内容
full_content=$(generate_til_template "$content" "$language" "$topic" "$category")

# 创建笔记
obsidian_ensure_running || exit 1
note_path=$(obsidian_create_note "$note_name" "$full_content" "3-Resources/TIL/" "$silent")
```

---

### Step 3: 设置属性

```bash
# 设置 YAML 属性
obsidian_set_property "$note_name" "type" "til" "string"
obsidian_set_property "$note_name" "language" "$language" "string"
obsidian_set_property "$note_name" "topic" "$topic" "string"
obsidian_set_property "$note_name" "category" "$category" "string"
obsidian_set_property "$note_name" "created" "$(timestamp_now)" "date"

# 设置标签（YAML list 格式）
tags="til,$language,$category"
obsidian_set_property "$note_name" "tags" "$tags" "list"
```

---

### Step 4: 推荐关联笔记

```bash
# 搜索相关 TIL
related=$(recommend_related_tils "$topic" "$language" 5)

if [ -n "$related" ]; then
    echo "🔗 推荐关联 (5 个):"
    for note in ${related//,/ }; do
        echo "• [[$note]]"
    done
fi
```

**搜索策略：**

| 维度 | 权重 | 方法 |
|------|------|------|
| 语言匹配 | 50% | `obsidian search "tag:#til AND language:$language"` |
| 主题关键词 | 30% | `obsidian search "tag:#til AND $keyword"` |
| 分类匹配 | 20% | `obsidian search "tag:#til AND category:$category"` |

---

### Step 5: 用户确认

**交互示例：**

```
✅ 已创建 TIL 笔记: TIL-2026-03-27-go-wait-timeout
📍 位置: 3-Resources/TIL/

📊 分析结果:
- 编程语言: Go
- 主题: WaitTimeout 新方法
- 分类: backend

🏷️ 推荐标签:
#til #go #backend #concurrency

🔗 推荐关联 (3 个):
• [[Go 并发模式]]
• [[sync.WaitGroup 源码分析]]
• [[Go 1.26 新特性]]

是否添加关联?
1. ✅ 添加所有关联
2. 🔗 选择性添加
3. ⏭️ 跳过
```

---

## TIL 模板结构

```markdown
---
type: til
created: 2026-03-27T23:48:00+08:00
language: go
topic: WaitTimeout 新方法
category: backend
tags:
  - til
  - go
  - concurrency
level: intermediate
source: manual
---

# Today I Learned: WaitTimeout 新方法

## 概述
[简要描述学到的知识点]

## 代码示例

\`\`\`go
[代码示例]
\`\`\`

## 关键点

1. **[核心概念]**
   - [要点说明]

2. **[适用场景]**
   - [场景描述]

3. **[注意事项]**
   - [潜在陷阱]

## 相关资源

- [[相关笔记 1]]
- [[相关笔记 2]]

## 参考链接

- [官方文档](https://example.com)

---
#til #go #backend
```

---

## 统计报告

### 生成统计

```bash
# 生成月度统计
generate_til_stats "month"
```

**输出示例：**

```json
{
  "period": "month",
  "total": 45,
  "period_count": 12,
  "by_language": {
    "go": 15,
    "typescript": 10,
    "python": 8
  },
  "by_category": {
    "backend": 18,
    "frontend": 12,
    "devops": 8
  }
}
```

### 生成索引

```bash
# 生成 TIL 索引页
generate_til_index "language"
```

**索引内容：**

```markdown
# TIL 索引

生成时间: 2026-03-27 23:48:00

## 统计

- 本月新增: 12 个
- 总计: 45 个

## 按语言分组

### go (15)

\`\`\`dataview
TABLE
  topic as "主题",
  created as "日期",
  category as "分类"
FROM "3-Resources/TIL"
WHERE language = "go"
SORT created DESC
\`\`\`

### typescript (10)
...
```

---

## 示例用法

### 场景 1: 代码片段

```
用户: TIL: Go 1.26 新增了 sync.WaitGroup.WaitTimeout 方法

Bot (调用 skill):
[检测语言: Go]
[提取主题: WaitTimeout 新方法]
[推断分类: backend]
[创建 TIL-2026-03-27-go-wait-timeout]
[关联: Go 并发模式, sync.WaitGroup 源码]

✅ 已创建 TIL 笔记
📊 分析结果:
- 编程语言: Go
- 主题: WaitTimeout 新方法
- 分类: backend
🔗 推荐关联: [[Go 并发模式]] [[sync.WaitGroup 源码]]
```

### 场景 2: 概念学习

```
用户: 今天学到了 PARA 方法

Bot:
[检测语言: text]
[提取主题: PARA 方法]
[推断分类: productivity]
[创建 TIL-2026-03-27-para-method]

✅ 已创建 TIL 笔记
📊 分析结果:
- 编程语言: text
- 主题: PARA 方法
- 分类: productivity
🔗 推荐关联: [[知识管理系统]] [[Zettelkasten 方法]]
```

---

## 高级功能

### 1. 代码片段索引

```bash
# 创建语言分组索引
create_snippet_index() {
  cat > "3-Resources/TIL/代码片段索引.md" <<EOF
# 代码片段索引

## Go (15)
\`\`\`dataview
TABLE topic, created, category
FROM "3-Resources/TIL"
WHERE language = "go"
SORT created DESC
\`\`\`

## TypeScript (12)
...
EOF
}
```

### 2. TIL 搜索

```bash
# 按语言搜索
search_til_by_language "go"

# 按主题搜索
search_til_by_topic "concurrency"
```

### 3. 自动标签推荐

```bash
# 基于内容推荐标签
recommend_tags() {
  local content=$1
  local language=$(detect_language "$content")

  tags="til,$language"

  # 检测主题
  if echo "$content" | grep -qi "concurrent\|goroutine"; then
    tags+=",concurrency"
  fi

  echo "$tags"
}
```

---

## 定期维护

### 每周任务

```bash
# 每周日执行
weekly_til_maintenance() {
  # 1. 更新索引
  create_snippet_index

  # 2. 生成统计报告
  generate_til_report

  # 3. 检测孤岛 TIL (无关联)
  for til in $(obsidian list path="3-Resources/TIL"); do
    connections=$(count_connections "$til")
    if [ $connections -eq 0 ]; then
      echo "🏝️ 孤岛 TIL: $til"
      recommend_related_notes "$til"
    fi
  done
}
```

---

## 性能优化

### 缓存策略

```bash
# 缓存语言相关的 TIL 列表
cache_file="/tmp/til-go-cache.txt"
if [ $(file_age_days "$cache_file") -gt 1 ]; then
    obsidian_search "type:til AND language:go" 100 > "$cache_file"
fi
```

### 批量创建

```bash
# ✅ 高效: 创建时设置所有属性
obsidian create \
  name="$note_name" \
  content="$content" \
  --property tags="$tags" \
  --property language="$language" \
  --property category="$category" \
  silent
```

---

## 配置选项

### 默认模板

编辑 `scripts/til-manager.sh` 中的 `generate_til_template()` 函数。

### 自动化行为

```bash
# 默认行为
auto_language=true      # 自动检测语言
auto_category=true      # 自动推断分类
auto_related=true       # 自动推荐关联
silent=false            # 静默模式
```

---

## 参考资源

**TIL 最佳实践：**
- [[til-best-practices]] - TIL 写作原则、代码片段管理、标签系统

**共享工具：**
- [[yaml-best-practices]] - YAML 属性格式规范
- [[para-zettelkasten-method]] - 知识管理方法

**外部资源：**
- [TIL GitHub Collection](https://github.com/search?q=topic%3Atil)
- [Go TIL Examples](https://github.com/jbranchaud/til)

---

**版本：** 2.0.0 (2026-03-27)
**依赖：** obsidian-skills-shared (共享库)

---
name: obsidian-skills-shared
description: Shared utilities and best practices for all Obsidian skills. DO NOT INVOKE DIRECTLY - this is a library skill that other Obsidian skills depend on.
---

# Obsidian Skills Shared Library

**⚠️ 这是一个库 skill，不要直接调用！**

其他 7 个 Obsidian skills 依赖此 skill 提供的：
- ✅ 通用工具函数
- ✅ Obsidian CLI 封装
- ✅ 最佳实践文档
- ✅ 共享模板

---

## 📦 包含内容

### 1. 脚本库 (`scripts/`)

#### `common/utils.sh`

**通用工具函数：**
- `slugify()` - 字符串转 URL-safe slug
- `extract_keywords()` - 提取关键词（TF-IDF 近似）
- `calculate_similarity()` - 计算文本相似度
- `timestamp_now()` - 获取当前时间戳
- `days_between()` - 计算日期差
- `detect_language()` - 检测编程语言
- `extract_wikilinks()` - 提取 wikilinks
- `confirm()` - 交互式确认
- `select_option()` - 多选项选择

**使用示例：**

```bash
# 在其他 skill 中引用
source ~/.claude/skills/obsidian-skills-shared/scripts/common/utils.sh

# 使用工具函数
slug_name=$(slugify "知识图谱分析工具")
# 输出: zhi-shi-tu-pu-fen-xi-gong-ju

keywords=$(extract_keywords "AI 辅助的 Obsidian 知识管理工具" 5)
# 输出: AI 辅助 Obsidian 知识 管理

if confirm "是否添加推荐的关联?"; then
    # 用户确认后的操作
fi
```

---

#### `common/obsidian-helpers.sh`

**Obsidian CLI 封装函数：**
- `obsidian_create_note()` - 创建笔记（支持属性）
- `obsidian_read_note()` - 读取笔记内容
- `obsidian_append_to_note()` - 追加内容
- `obsidian_set_property()` - 设置 YAML 属性（支持 list）
- `obsidian_get_property()` - 获取属性
- `obsidian_search()` - 搜索笔记
- `obsidian_get_all_tags()` - 获取所有标签
- `obsidian_add_tags()` - 添加标签
- `obsidian_add_task()` - 添加任务（支持截止日期、优先级）
- `obsidian_detect_islands()` - 检测知识孤岛
- `obsidian_ensure_running()` - 确保 Obsidian 运行

**使用示例：**

```bash
# 在其他 skill 中引用
source ~/.claude/skills/obsidian-skills-shared/scripts/common/obsidian-helpers.sh

# 确保 Obsidian 运行
obsidian_ensure_running || exit 1

# 创建笔记并设置属性
obsidian_create_note "灵感-AI图谱" "内容..." "0-Inbox/" true
obsidian_set_property "灵感-AI图谱" "tags" "灵感/AI,技术/Obsidian" "list"

# 添加任务
obsidian_add_task "项目笔记" "实现图谱分析" "2026-04-15" "高"

# 检测孤岛
islands=$(obsidian_detect_islands 2)
echo "发现 $(echo "$islands" | wc -l) 个知识孤岛"
```

---

### 2. 参考文档 (`references/`)

#### `common/yaml-best-practices.md`

**YAML Frontmatter 最佳实践：**
- ✅ 标签格式规范（YAML list vs 字符串）
- ✅ 日期格式标准（ISO 8601）
- ✅ 标签层级结构建议
- ✅ 常见属性类型定义
- ✅ Obsidian CLI 命令速查
- ✅ 快速检查清单

**引用方式：**

```markdown
<!-- 在其他 skill 的 SKILL.md 中 -->
详细格式规范请参考 [[yaml-best-practices]]
```

---

#### `common/para-zettelkasten-method.md`

**知识管理方法论：**
- ✅ PARA 方法详解
- ✅ Zettelkasten 方法详解
- ✅ 结合方案（推荐 Vault 结构）
- ✅ 工作流整合
- ✅ 实践指南（初/中/高级）
- ✅ 学习路径

**引用方式：**

```markdown
<!-- 在其他 skill 的 SKILL.md 中 -->
知识组织方法请参考 [[para-zettelkasten-method]]
```

---

### 3. 模板库 (`assets/templates/`)

未来可添加：
- `project-template.md` - 项目笔记模板
- `meeting-template.md` - 会议记录模板
- `til-template.md` - TIL 笔记模板

---

## 🔧 如何在其他 Skills 中使用

### 方法 1: Source 脚本（推荐）

```bash
# 在 SKILL.md 的 Step 1 中
source ~/.claude/skills/obsidian-skills-shared/scripts/common/utils.sh
source ~/.claude/skills/obsidian-skills-shared/scripts/common/obsidian-helpers.sh
```

### 方法 2: 引用参考文档

```markdown
<!-- 在 SKILL.md 中添加链接 -->
详细最佳实践请参考：
- [[yaml-best-practices]] - YAML 格式规范
- [[para-zettelkasten-method]] - 知识管理方法
```

---

## 📋 依赖此 Skill 的 Skills

1. **obsidian-til** - TIL 笔记管理
2. **obsidian-capture** - 快速捕获
3. **obsidian-maintain** - 定期维护
4. **obsidian-graph** - 知识图谱分析
5. **obsidian-connect** - 知识关联分析
6. **obsidian-brainstorm** - 头脑风暴
7. **obsidian-project** - 项目管理

---

## 🚀 性能优势

使用共享库可以：

1. **减少重复代码** - 7 个 skills 复用相同函数
2. **降低 token 消耗** - SKILL.md 更精简
3. **统一维护** - 修改一处，所有 skills 受益
4. **易于测试** - 工具函数独立测试

---

## 📚 参考资料

- [Obsidian CLI Documentation](https://help.obsidian.md/cli)
- [PARA Method](https://fortelabs.com/blog/para-method/)
- [Zettelkasten Introduction](https://zettelkasten.de/introduction/)
- [YAML Frontmatter Best Practices](https://help.obsidian.md/Advanced+topics/YAML+front+matter)

---

**版本：** 1.0.0 (2026-03-27)
**维护者：** Bot-03 Obsidian Knowledge Steward

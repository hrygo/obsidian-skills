#!/bin/bash
# Obsidian CLI helper functions
# Version: 1.0.0 (2026-03-27)
# Requires: obsidian CLI (https://help.obsidian.md/cli)

# ==============================================================================
# Note Operations
# ==============================================================================

# Create a new note with optional properties
obsidian_create_note() {
    local name="$1"
    local content="$2"
    local path="${3:-0-Inbox/}"
    local silent="${4:-false}"

    local cmd="obsidian create name=\"$name\" content=\"$content\" path=\"$path\""

    if [ "$silent" = "true" ]; then
        cmd="$cmd silent"
    fi

    eval "$cmd"
}

# Read note content
obsidian_read_note() {
    local note="$1"
    obsidian read file="$note"
}

# Append content to note
obsidian_append_to_note() {
    local note="$1"
    local content="$2"
    obsidian append file="$note" content="$content"
}

# Edit note (replace content)
obsidian_edit_note() {
    local note="$1"
    local content="$2"
    obsidian edit file="$note" content="$content"
}

# Delete note
obsidian_delete_note() {
    local note="$1"
    obsidian delete file="$note"
}

# Move note to new path
obsidian_move_note() {
    local note="$1"
    local new_path="$2"
    obsidian move file="$note" path="$new_path"
}

# ==============================================================================
# Property Operations
# ==============================================================================

# Set note property (YAML frontmatter)
# Usage: obsidian_set_property "note-name" "tags" "tag1,tag2,tag3" "list"
obsidian_set_property() {
    local note="$1"
    local property="$2"
    local value="$3"
    local type="${4:-string}"  # string, list, date, number

    local cmd="obsidian property:set name=\"$property\" value=\"$value\""

    if [ "$type" = "list" ]; then
        cmd="$cmd type=list"
    fi

    cmd="$cmd file=\"$note\""

    eval "$cmd"
}

# Get note property
obsidian_get_property() {
    local note="$1"
    local property="$2"
    obsidian property:get name="$property" file="$note"
}

# ==============================================================================
# Search Operations
# ==============================================================================

# Search notes by query
obsidian_search() {
    local query="$1"
    local limit="${2:-10}"
    local path="${3:-}"

    local cmd="obsidian search query=\"$query\" limit=$limit"

    if [ -n "$path" ]; then
        cmd="$cmd path=\"$path\""
    fi

    eval "$cmd"
}

# List all notes in path
obsidian_list_notes() {
    local path="${1:-}"

    if [ -n "$path" ]; then
        obsidian list path="$path"
    else
        obsidian list
    fi
}

# Get backlinks to a note
obsidian_get_backlinks() {
    local note="$1"
    obsidian backlinks file="$note"
}

# ==============================================================================
# Tag Operations
# ==============================================================================

# Get all tags in vault (sorted by frequency)
obsidian_get_all_tags() {
    local limit="${1:-50}"
    obsidian tags sort=count limit=$limit
}

# Get tags for specific note
obsidian_get_note_tags() {
    local note="$1"
    obsidian property:get name="tags" file="$note"
}

# Add tags to note
obsidian_add_tags() {
    local note="$1"
    shift
    local tags=("$@")

    # Get existing tags
    local existing=$(obsidian_get_note_tags "$note")

    # Merge and deduplicate
    local all_tags=$(echo -e "${existing}\n${tags[*]}" | tr ',' '\n' | sort -u | tr '\n' ',' | sed 's/,$//')

    # Set merged tags
    obsidian_set_property "$note" "tags" "$all_tags" "list"
}

# ==============================================================================
# Task Operations (requires Tasks plugin)
# ==============================================================================

# Get all tasks in a note
obsidian_get_tasks() {
    local note="$1"
    local status="${2:-all}"  # all, completed, incomplete

    local cmd="obsidian tasks file=\"$note\""

    if [ "$status" != "all" ]; then
        cmd="$cmd --$status"
    fi

    eval "$cmd"
}

# Add task to note
obsidian_add_task() {
    local note="$1"
    local description="$2"
    local due_date="${3:-}"
    local priority="${4:-中}"  # 高, 中, 低

    local priority_emoji
    case $priority in
        高) priority_emoji="⏫" ;;
        中) priority_emoji="🔼" ;;
        低) priority_emoji="🔽" ;;
        *) priority_emoji="" ;;
    esac

    local task_line="- [ ] $description #task"

    if [ -n "$due_date" ]; then
        task_line="$task_line 📅 $due_date"
    fi

    if [ -n "$priority_emoji" ]; then
        task_line="$task_line $priority_emoji"
    fi

    obsidian_append_to_note "$note" "\n$task_line"
}

# ==============================================================================
# Connection Analysis
# ==============================================================================

# Count total wikilinks in a note
obsidian_count_links() {
    local note="$1"
    local content=$(obsidian_read_note "$note")
    extract_wikilinks "$content" | wc -l
}

# Check if note has connection to another note
obsidian_has_connection() {
    local note1="$1"
    local note2="$2"

    local content=$(obsidian_read_note "$note1")
    extract_wikilinks "$content" | grep -q "^$note2$"
}

# Get all connected notes
obsidian_get_connections() {
    local note="$1"
    local content=$(obsidian_read_note "$note")
    extract_wikilinks "$content"
}

# ==============================================================================
# Vault Health
# ==============================================================================

# Check if Obsidian is running
obsidian_is_running() {
    obsidian info &>/dev/null
}

# Get vault statistics
obsidian_vault_stats() {
    local total_notes=$(obsidian_list_notes | wc -l)
    local total_tags=$(obsidian_get_all_tags 1000 | wc -l)

    echo "Total notes: $total_notes"
    echo "Total tags: $total_tags"
}

# Detect island notes (no connections)
obsidian_detect_islands() {
    local min_connections="${1:-2}"

    for note in $(obsidian_list_notes); do
        local inlinks=$(obsidian_get_backlinks "$note" | wc -l)
        local outlinks=$(obsidian_count_links "$note")
        local total=$((inlinks + outlinks))

        if [ $total -lt $min_connections ]; then
            echo "$note"
        fi
    done
}

# ==============================================================================
# Error Handling
# ==============================================================================

# Ensure Obsidian is running
obsidian_ensure_running() {
    if ! obsidian_is_running; then
        echo "❌ Obsidian is not running"
        echo "Please start Obsidian: open -a Obsidian"
        return 1
    fi
}

# Check if note exists
obsidian_note_exists() {
    local note="$1"
    obsidian_search "$note" limit=1 | grep -q "^$note$"
}

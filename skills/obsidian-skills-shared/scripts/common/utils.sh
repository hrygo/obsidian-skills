#!/bin/bash
# Common utility functions for Obsidian skills
# Version: 1.0.0 (2026-03-27)

# ==============================================================================
# String Utilities
# ==============================================================================

# Convert string to URL-safe slug
slugify() {
    local input="$1"
    echo "$input" | iconv -t ascii//TRANSLIT | sed -E 's/[^a-zA-Z0-9]+/-/g' | sed -E 's/^-+|-+$//g' | tr '[:upper:]' '[:lower:]'
}

# Extract keywords from text (simple TF-IDF approximation)
extract_keywords() {
    local text="$1"
    local count="${2:-5}"

    # Remove common words and extract meaningful terms
    echo "$text" | grep -oE '\b[a-zA-Z]{3,}\b' | \
        grep -vEw '(the|and|for|are|but|not|you|all|can|had|her|was|one|our|out|has|have|been|will|your|from|they|with|this|that|these|those|what|which|who|when|where|why|how)' | \
        sort | uniq -c | sort -rn | head -n "$count" | awk '{print $2}'
}

# Calculate similarity between two strings (Jaccard similarity)
calculate_similarity() {
    local str1="$1"
    local str2="$2"

    # Split into words and calculate intersection
    local words1=$(echo "$str1" | tr ' ' '\n' | sort -u)
    local words2=$(echo "$str2" | tr ' ' '\n' | sort -u)

    local intersection=$(comm -12 <(echo "$words1") <(echo "$words2") | wc -l)
    local union=$(comm -12 <(echo "$words1") <(echo "$words2") | wc -l)
    local total=$(echo -e "$words1\n$words2" | sort -u | wc -l)

    if [ $total -eq 0 ]; then
        echo 0
    else
        echo $((intersection * 100 / total))
    fi
}

# ==============================================================================
# Date Utilities
# ==============================================================================

# Get current timestamp in ISO 8601 format
timestamp_now() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}

# Get current date in YYYY-MM-DD format
date_today() {
    date +"%Y-%m-%d"
}

# Calculate days between two dates
days_between() {
    local date1="$1"
    local date2="$2"

    local d1=$(date -j -f "%Y-%m-%d" "$date1" "+%s")
    local d2=$(date -j -f "%Y-%m-%d" "$date2" "+%s")

    echo $(( (d2 - d1) / 86400 ))
}

# ==============================================================================
# File Utilities
# ==============================================================================

# Check if a file exists
file_exists() {
    local path="$1"
    [ -f "$path" ]
}

# Ensure directory exists
ensure_dir() {
    local dir="$1"
    mkdir -p "$dir"
}

# Get file age in days
file_age_days() {
    local file="$1"
    local now=$(date +%s)
    local file_time=$(stat -f %m "$file" 2>/dev/null || stat -c %Y "$file" 2>/dev/null)

    echo $(( (now - file_time) / 86400 ))
}

# ==============================================================================
# Text Processing
# ==============================================================================

# Detect programming language from code snippet
detect_language() {
    local code="$1"

    if echo "$code" | grep -qE '\b(func|package|import|goroutine|channel)\b'; then
        echo "go"
    elif echo "$code" | grep -qE '\b(def|class|import|from|python)\b'; then
        echo "python"
    elif echo "$code" | grep -qE '\b(function|const|let|var|=>|async|await)\b'; then
        echo "typescript"
    elif echo "$code" | grep -qE '\b(SELECT|FROM|WHERE|INSERT|UPDATE|DELETE)\b'; then
        echo "sql"
    elif echo "$code" | grep -qE '\b(func|if|else|for|return)\b'; then
        echo "go"
    else
        echo "text"
    fi
}

# Extract wikilinks from content
extract_wikilinks() {
    local content="$1"
    echo "$content" | grep -oE '\[\[([^\]]+)\]\]' | sed 's/\[\[\(.*\)\]\]/\1/' | cut -d'|' -f1 | cut -d'#' -f1
}

# Count wikilinks in content
count_wikilinks() {
    local content="$1"
    extract_wikilinks "$content" | wc -l
}

# ==============================================================================
# Validation
# ==============================================================================

# Validate YAML frontmatter
validate_frontmatter() {
    local content="$1"

    # Check if starts with ---
    if ! echo "$content" | head -1 | grep -q '^---$'; then
        return 1
    fi

    # Check if has closing ---
    if ! echo "$content" | grep -n '^---$' | wc -l | grep -q '2'; then
        return 1
    fi

    return 0
}

# ==============================================================================
# Interactive Helpers
# ==============================================================================

# Ask user for confirmation
confirm() {
    local prompt="${1:-Continue?}"
    local default="${2:-n}"

    if [ "$default" = "y" ]; then
        read -p "$prompt [Y/n]: " response
        [ -z "$response" ] && response="y"
    else
        read -p "$prompt [y/N]: " response
        [ -z "$response" ] && response="n"
    fi

    [[ "$response" =~ ^[Yy]$ ]]
}

# Select from multiple options
select_option() {
    local prompt="$1"
    shift
    local options=("$@")

    echo "$prompt"
    local i=1
    for opt in "${options[@]}"; do
        echo "  $i) $opt"
        ((i++))
    done

    local choice
    read -p "Select [1-${#options[@]}]: " choice

    if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#options[@]} ]; then
        echo "${options[$((choice-1))]}"
        return 0
    else
        return 1
    fi
}

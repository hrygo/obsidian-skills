#!/bin/bash
# Obsidian Skills for Claude Code - Installer
# Usage: ./install.sh [mode] [options]
#
# Modes:
#   --agents          Copy to ~/.agents/skills only (always overwrites)
#   --claude          Symlink to ~/.claude/skills only
#   --both            Copy to agents + symlink to claude
#   --symlink         Copy to agents + symlink to claude (default, same as --both)
#
# Options:
#   --uninstall, -u   Remove installed skills
#   --help, -h        Show this help

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENTS_DIR="$HOME/.agents/skills"
CLAUDE_DIR="$HOME/.claude/skills"
UNINSTALL=false
MODE="symlink"

# ─── Parse Args ─────────────────────────────────────────────

while [[ $# -gt 0 ]]; do
    case "$1" in
        --agents)   MODE="agents" ;;
        --claude)   MODE="claude" ;;
        --both)     MODE="both" ;;
        --symlink)  MODE="symlink" ;;
        --uninstall|-u) UNINSTALL=true ;;
        --help|-h)
            sed -n '2,13p' "$0" | sed 's/^# //'
            echo ""
            echo "Examples:"
            echo "  ./install.sh                  # copy to agents + symlink to claude (default)"
            echo "  ./install.sh --agents          # copy to ~/.agents/skills only"
            echo "  ./install.sh --uninstall       # remove all"
            exit 0
            ;;
        *) echo "Unknown option: $1. Use --help for usage."; exit 1 ;;
    esac
    shift
done

# ─── Helpers ────────────────────────────────────────────────

# Copy skill to agents dir (always overwrites)
copy_skill() {
    local src="$1"
    local name
    name=$(basename "$src")
    local target="$AGENTS_DIR/$name"

    rm -rf "$target"
    cp -r "$src" "$target"
    echo "  Copied: $name"
}

# Create symlink in claude dir pointing to agents dir
symlink_skill() {
    local name="$1"
    local claude_link="$CLAUDE_DIR/$name"
    local agents_link="$AGENTS_DIR/$name"

    if [ -L "$claude_link" ]; then
        rm "$claude_link"
    elif [ -d "$claude_link" ]; then
        mv "$claude_link" "$claude_link.bak.$(date +%Y%m%d%H%M%S)"
    fi
    ln -s "$agents_link" "$claude_link"
    echo "  Linked: claude/$name -> agents/$name"
}

# Remove skills from a directory
remove_skills() {
    local dest_dir="$1"
    local label="$2"
    local count=0

    for skill_dir in "$REPO_DIR"/skills/obsidian-*/; do
        [ -d "$skill_dir" ] || continue
        local name
        name=$(basename "$skill_dir")
        local target="$dest_dir/$name"

        if [ -e "$target" ]; then
            rm -rf "$target"
            echo "  Removed: $name ($label)"
            count=$((count+1))
        fi
    done
    echo "  Removed $count skills from $label"
}

# Show installed skills
show_installed() {
    local dest_dir="$1"
    local label="$2"

    echo ""
    echo "$label:"
    found=false
    for f in "$dest_dir"/obsidian-*; do
        [ -e "$f" ] || continue
        found=true
        name=$(basename "$f")
        if [ -L "$f" ]; then
            echo "  $name -> $(readlink "$f")"
        else
            echo "  $name (copy)"
        fi
    done
    [ "$found" = false ] && echo "  (none)"
    return 0
}

# ─── Uninstall ──────────────────────────────────────────────

if [ "$UNINSTALL" = true ]; then
    echo "Removing obsidian skills..."
    echo ""

    case "$MODE" in
        agents)
            remove_skills "$AGENTS_DIR" "~/.agents/skills"
            ;;
        claude)
            remove_skills "$CLAUDE_DIR" "~/.claude/skills"
            ;;
        both|symlink)
            remove_skills "$CLAUDE_DIR" "~/.claude/skills"
            remove_skills "$AGENTS_DIR" "~/.agents/skills"
            ;;
    esac

    echo ""
    echo "Done."
    exit 0
fi

# ─── Install ────────────────────────────────────────────────

echo "Installing Obsidian Skills (mode: $MODE)..."
echo ""

count=0

mkdir -p "$AGENTS_DIR" "$CLAUDE_DIR"

for skill_dir in "$REPO_DIR"/skills/obsidian-*/; do
    [ -d "$skill_dir" ] || continue
    sk_name=$(basename "$skill_dir")

    case "$MODE" in
        agents)
            copy_skill "$skill_dir"
            count=$((count+1))
            ;;
        claude)
            # Only symlink — assumes agents already has the copy
            symlink_skill "$sk_name"
            count=$((count+1))
            ;;
        both|symlink)
            copy_skill "$skill_dir"
            symlink_skill "$sk_name"
            count=$((count+1))
            ;;
    esac
done

echo ""
echo "Done: $count skills installed"

case "$MODE" in
    agents)
        show_installed "$AGENTS_DIR" "~/.agents/skills"
        ;;
    claude)
        show_installed "$CLAUDE_DIR" "~/.claude/skills"
        ;;
    both|symlink)
        show_installed "$AGENTS_DIR" "~/.agents/skills"
        show_installed "$CLAUDE_DIR" "~/.claude/skills"
        ;;
esac

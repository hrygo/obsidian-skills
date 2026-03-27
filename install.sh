#!/bin/bash
# Obsidian Skills for Claude Code - Installer
# Usage: ./install.sh [mode] [options]
#
# Modes:
#   --agents          Install to ~/.agents/skills only
#   --claude          Install to ~/.claude/skills only
#   --both            Install to both directories
#   --symlink         Install to ~/.agents/skills, symlink to ~/.claude/skills (default)
#
# Options:
#   --uninstall, -u   Remove installed skills
#   --force, -f       Overwrite existing directories (backup first)
#   --help, -h        Show this help

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AGENTS_DIR="$HOME/.agents/skills"
CLAUDE_DIR="$HOME/.claude/skills"
FORCE=false
UNINSTALL=false
MODE="symlink"  # agents | claude | both | symlink

# ─── Parse Args ─────────────────────────────────────────────

while [[ $# -gt 0 ]]; do
    case "$1" in
        --agents)   MODE="agents" ;;
        --claude)   MODE="claude" ;;
        --both)     MODE="both" ;;
        --symlink)  MODE="symlink" ;;
        --uninstall|-u) UNINSTALL=true ;;
        --force|-f) FORCE=true ;;
        --help|-h)
            sed -n '2,11p' "$0" | sed 's/^# //'
            echo ""
            echo "Examples:"
            echo "  ./install.sh                  # symlink mode (default)"
            echo "  ./install.sh --agents          # ~/.agents/skills only"
            echo "  ./install.sh --claude          # ~/.claude/skills only"
            echo "  ./install.sh --both            # install to both"
            echo "  ./install.sh --symlink         # agents + symlink to claude"
            echo "  ./install.sh --uninstall       # remove all"
            exit 0
            ;;
        *) echo "Unknown option: $1. Use --help for usage."; exit 1 ;;
    esac
    shift
done

# ─── Helpers ────────────────────────────────────────────────

install_skill() {
    local src="$1"
    local dest_dir="$2"
    local name=$(basename "$src")
    local target="$dest_dir/$name"

    if [ -L "$target" ]; then
        rm "$target"
        ln -s "$src" "$target"
        echo "  Updated: $name"
    elif [ -d "$target" ]; then
        if [ "$FORCE" = true ]; then
            local backup="$target.bak.$(date +%Y%m%d%H%M%S)"
            mv "$target" "$backup"
            ln -s "$src" "$target"
            echo "  Replaced: $name (backup: $(basename "$backup"))"
        else
            echo "  Skipped: $name (exists, use --force)"
            return 1
        fi
    else
        ln -s "$src" "$target"
        echo "  Installed: $name"
    fi
    return 0
}

remove_skills() {
    local dest_dir="$1"
    local label="$2"
    local count=0

    for skill_dir in "$REPO_DIR"/skills/obsidian-*/; do
        [ -d "$skill_dir" ] || continue
        local name=$(basename "$skill_dir")
        local target="$dest_dir/$name"

        if [ -L "$target" ]; then
            rm "$target"
            echo "  Removed: $name ($label)"
            ((count++))
        fi
    done
    return $count
}

show_installed() {
    local dest_dir="$1"
    local label="$2"

    echo ""
    echo "$label:"
    ls -1d "$dest_dir"/obsidian-* 2>/dev/null | while read f; do
        local name=$(basename "$f")
        if [ -L "$f" ]; then
            echo "  $name -> $(readlink "$f")"
        else
            echo "  $name (local)"
        fi
    done || echo "  (none)"
}

# ─── Uninstall ──────────────────────────────────────────────

if [ "$UNINSTALL" = true ]; then
    echo "Removing obsidian skills..."

    case "$MODE" in
        agents|symlink)
            remove_skills "$AGENTS_DIR" "agents"
            if [ "$MODE" = "symlink" ]; then
                remove_skills "$CLAUDE_DIR" "claude"
            fi
            ;;
        claude)
            remove_skills "$CLAUDE_DIR" "claude"
            ;;
        both)
            remove_skills "$AGENTS_DIR" "agents"
            remove_skills "$CLAUDE_DIR" "claude"
            ;;
    esac

    echo "Done."
    exit 0
fi

# ─── Install ────────────────────────────────────────────────

echo "Installing Obsidian Skills (mode: $MODE)..."
echo ""

installed=0
skipped=0

for skill_dir in "$REPO_DIR"/skills/obsidian-*/; do
    [ -d "$skill_dir" ] || continue

    case "$MODE" in
        agents)
            mkdir -p "$AGENTS_DIR"
            install_skill "$skill_dir" "$AGENTS_DIR" && ((installed++)) || ((skipped++))
            ;;
        claude)
            mkdir -p "$CLAUDE_DIR"
            install_skill "$skill_dir" "$CLAUDE_DIR" && ((installed++)) || ((skipped++))
            ;;
        both)
            mkdir -p "$AGENTS_DIR" "$CLAUDE_DIR"
            local_ok=true
            install_skill "$skill_dir" "$AGENTS_DIR" && ((installed++)) || { ((skipped++)); local_ok=false; }
            if [ "$local_ok" = true ]; then
                install_skill "$skill_dir" "$CLAUDE_DIR" && ((installed++)) || ((skipped++))
            fi
            ;;
        symlink)
            mkdir -p "$AGENTS_DIR" "$CLAUDE_DIR"
            if install_skill "$skill_dir" "$AGENTS_DIR"; then
                ((installed++))
                # Symlink from claude -> agents
                local name=$(basename "$skill_dir")
                local claude_target="$CLAUDE_DIR/$name"
                local agents_target="$AGENTS_DIR/$name"

                if [ -L "$claude_target" ]; then
                    rm "$claude_target"
                elif [ -d "$claude_target" ] && [ "$FORCE" = true ]; then
                    mv "$claude_target" "$claude_target.bak.$(date +%Y%m%d%H%M%S)"
                elif [ -d "$claude_target" ]; then
                    echo "  Skipped symlink: $name (claude dir exists, use --force)"
                    ((skipped++))
                    continue
                fi
                ln -s "$agents_target" "$claude_target"
                echo "  Linked: claude/$name -> agents/$name"
            else
                ((skipped++))
            fi
            ;;
    esac
done

echo ""
echo "Results: $installed installed, $skipped skipped"

case "$MODE" in
    agents)   show_installed "$AGENTS_DIR" "~/.agents/skills" ;;
    claude)   show_installed "$CLAUDE_DIR" "~/.claude/skills" ;;
    both|symlink)
        show_installed "$AGENTS_DIR" "~/.agents/skills"
        show_installed "$CLAUDE_DIR" "~/.claude/skills"
        ;;
esac

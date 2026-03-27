#!/bin/bash
# Obsidian Skills for Claude Code - Installer
# Usage: ./install.sh [--uninstall] [--force]

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILLS_DIR="$HOME/.claude/skills"
FORCE=false
UNINSTALL=false

# Parse args
for arg in "$@"; do
    case "$arg" in
        --uninstall|-u) UNINSTALL=true ;;
        --force|-f) FORCE=true ;;
        --help|-h)
            echo "Usage: ./install.sh [--uninstall] [--force]"
            echo ""
            echo "Options:"
            echo "  --uninstall, -u  Remove all obsidian skill symlinks"
            echo "  --force, -f      Overwrite existing directories (backup first)"
            echo "  --help, -h       Show this help"
            exit 0
            ;;
    esac
done

# Uninstall mode
if [ "$UNINSTALL" = true ]; then
    echo "Removing obsidian skill symlinks..."
    for skill_dir in "$REPO_DIR"/skills/obsidian-*/; do
        name=$(basename "$skill_dir")
        target="$SKILLS_DIR/$name"
        if [ -L "$target" ]; then
            rm "$target"
            echo "  Removed: $name"
        elif [ -d "$target" ]; then
            echo "  Skipped (not a symlink): $name"
        fi
    done
    echo "Done."
    exit 0
fi

# Install mode
echo "Installing Obsidian Skills for Claude Code..."
echo ""

mkdir -p "$SKILLS_DIR"

installed=0
skipped=0

for skill_dir in "$REPO_DIR"/skills/obsidian-*/; do
    [ -d "$skill_dir" ] || continue
    name=$(basename "$skill_dir")
    target="$SKILLS_DIR/$name"

    if [ -L "$target" ]; then
        # Already a symlink — update it
        rm "$target"
        ln -s "$skill_dir" "$target"
        echo "  Updated: $name"
        ((installed++))
    elif [ -d "$target" ]; then
        # Existing directory
        if [ "$FORCE" = true ]; then
            backup="$target.bak.$(date +%Y%m%d%H%M%S)"
            mv "$target" "$backup"
            ln -s "$skill_dir" "$target"
            echo "  Replaced: $name (backup: $(basename "$backup"))"
            ((installed++))
        else
            echo "  Skipped: $name (already exists, use --force to overwrite)"
            ((skipped++))
        fi
    else
        ln -s "$skill_dir" "$target"
        echo "  Installed: $name"
        ((installed++))
    fi
done

echo ""
echo "Results: $installed installed, $skipped skipped"

if [ "$skipped" -gt 0 ]; then
    echo ""
    echo "Tip: Run with --force to replace existing skill directories (backups created automatically)"
fi

echo ""
echo "Installed skills:"
ls -1 "$SKILLS_DIR"/obsidian-* 2>/dev/null | while read f; do
    name=$(basename "$f")
    if [ -L "$f" ]; then
        echo "  $name -> $(readlink "$f")"
    else
        echo "  $name (local)"
    fi
done

#!/usr/bin/env bash
## Usage: bash scripts/link.sh
## Links the tracked config files into the home directory.
## The script links single files only. It never links a whole tool directory,
## because tools write tokens and history into those directories.

set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"

## link_file SOURCE TARGET
## Makes TARGET a symlink to SOURCE. Keeps a copy of an existing file.
link_file() {
    local source="$1" target="$2"

    if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
        echo "ok      $target"
        return
    fi

    mkdir -p "$(dirname "$target")"
    if [ -e "$target" ] || [ -L "$target" ]; then
        mv "$target" "$target.backup-$STAMP"
        echo "backup  $target.backup-$STAMP"
    fi
    ln -s "$source" "$target"
    echo "link    $target"
}

## copy_once SOURCE TARGET
## Copies SOURCE to TARGET only when TARGET does not exist.
## Use this for files that the tool rewrites.
copy_once() {
    local source="$1" target="$2"

    if [ -e "$target" ]; then
        echo "keep    $target"
        return
    fi
    mkdir -p "$(dirname "$target")"
    cp "$source" "$target"
    echo "copy    $target"
}

link_file "$DOTFILES/config/.zshrc" "$HOME/.zshrc"
link_file "$DOTFILES/config/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
copy_once "$DOTFILES/config/claude/settings.json" "$HOME/.claude/settings.json"

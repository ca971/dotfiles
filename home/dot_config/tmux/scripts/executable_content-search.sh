#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_content-search.sh
# @description Ripgrep and fzf picker for searching file contents.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# content-search.sh — ripgrep + fzf content picker
# ==============================================================================
# Searches file contents in the current directory (or an explicit one) and
# opens the selected match in Neovim at the right line.
#
# Usage: content-search.sh [directory]
# ==============================================================================

set -euo pipefail

dir="${1:-.}"

if [ ! -d "$dir" ]; then
  echo "content-search: not a directory: $dir" >&2
  exit 1
fi
if ! command -v rg >/dev/null 2>&1; then
  echo "content-search: ripgrep (rg) not found" >&2
  exit 1
fi

selected=$(
  rg --line-number --no-heading --color never --hidden --glob '!.git' . "$dir" 2>/dev/null |
    fzf --reverse --height=100% --border=none \
      --delimiter=':' \
      --prompt='  search > ' \
      --header="  $dir  " \
      --preview='bat --color=always --style=numbers --highlight-line {2} -- {1} 2>/dev/null' \
      --preview-window='right:60%:wrap'
) || exit 1

[ -n "$selected" ] || exit 1

path="${selected%%:*}"
rest="${selected#*:}"
line="${rest%%:*}"

exec nvim "+${line}" -- "$path"

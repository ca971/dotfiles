#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_file-picker.sh
# @description Fd, fzf, and bat picker that opens the selected file in
#              Neovim.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# file-picker.sh — fd + fzf + bat file picker; opens the selection in Neovim
# ==============================================================================
# Usage:
#   file-picker.sh [directory]
# ==============================================================================

set -euo pipefail

dir="${1:-.}"

if [ ! -d "$dir" ]; then
  echo "file-picker: not a directory: $dir" >&2
  exit 1
fi

selected=$(
  fd --type f --hidden --follow --exclude .git . "$dir" |
    fzf --reverse --height=100% --border=none \
      --prompt='  file > ' \
      --header="  $dir  " \
      --preview='bat --color=always --style=numbers --line-range=:300 {} 2>/dev/null' \
      --preview-window='right:60%:wrap'
) || exit 1

[ -n "$selected" ] || exit 1

exec nvim -- "$selected"

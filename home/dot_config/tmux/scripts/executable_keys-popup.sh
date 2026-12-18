#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_keys-popup.sh
# @description Open the tmux cheatsheet in a popup or a fallback pager.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# Open the tmux cheat sheet in a popup, falling back to lighter pagers.

set -u

file="$HOME/.config/tmux/CHEATSHEET.md"

if command -v glow >/dev/null 2>&1; then
  # glow -p uses $PAGER and can return immediately (e.g. PAGER=most) inside a
  # display-popup, which makes tmux close the popup. Force a stable pager.
  PAGER=less glow -p "$file"
elif command -v bat >/dev/null 2>&1; then
  exec bat --style=plain --paging=always "$file"
else
  exec less -R "$file"
fi

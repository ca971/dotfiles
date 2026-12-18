#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_session-switcher.sh
# @description Fzf picker for tmux sessions with a window-list preview.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# session-switcher.sh — fzf session picker with a window-list preview
# ==============================================================================
# Usage:
#   session-switcher.sh [client-name]
# ==============================================================================

set -euo pipefail

client="${1:-}"

selected=$(
  tmux list-sessions -F '#{session_name}' 2>/dev/null |
    fzf --reverse --height=100% --border=none \
      --prompt='  session > ' \
      --header='  Sessions  ' \
      --preview='tmux list-windows -t {} -F "#{window_index}: #{window_name}"' \
      --preview-window='right:60%'
) || exit 1

[ -n "$selected" ] || exit 1

if [ -n "$client" ]; then
  tmux switch-client -c "$client" -t "$selected"
else
  tmux switch-client -t "$selected"
fi

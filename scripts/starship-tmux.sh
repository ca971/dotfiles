#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/starship-tmux.sh
# @description Starship custom tmux indicator: normal tmux icon, magnifier
#              when the current pane is zoomed.
# @author      ca971
# @license     MIT
# @since       2026-12-21
# @see         themes/starship-*.toml
# ═══════════════════════════════════════════════════════════════════════════

[ -n "${TMUX:-}" ] || exit 0

zoom=0
if [ -n "${TMUX_PANE:-}" ]; then
  zoom=$(tmux display-message -p -t "$TMUX_PANE" '#{window_zoomed_flag}' 2>/dev/null) || zoom=0
else
  zoom=$(tmux display-message -p '#{window_zoomed_flag}' 2>/dev/null) || zoom=0
fi

if [ "$zoom" = "1" ]; then
  printf '󰍉 tmux'
else
  printf ' tmux'
fi

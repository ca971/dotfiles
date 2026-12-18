#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_status-click.sh
# @description Dispatch mouse clicks on custom statusline ranges.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# status-click.sh — dispatch mouse clicks on user-defined statusline ranges
# ==============================================================================
# Called from the MouseDown1Status binding with:
#   status-click.sh 'SESS' '/dev/ttys000'
# The client argument is required so popups and alert jumps target the clicked
# client, not an arbitrary attached client.
# ==============================================================================

set -euo pipefail

range="${1:-}"
client="${2:-}"

if [ -z "$client" ]; then
  client=$(tmux display-message -p '#{client_name}' 2>/dev/null || true)
fi
[ -n "$client" ] || exit 0

dir=$(tmux display-message -p -c "$client" '#{pane_current_path}' 2>/dev/null || pwd)

open_popup() {
  local title="$1" width="$2" height="$3" start_dir="$4" command="$5"

  if [ -n "$start_dir" ]; then
    tmux display-popup -c "$client" -E -w "$width" -h "$height" -d "$start_dir" -T " $title " "$command"
  else
    tmux display-popup -c "$client" -E -w "$width" -h "$height" -T " $title " "$command"
  fi
}

case "$range" in
  'SESS')
    printf -v session_cmd '%q %q' "$HOME/.config/tmux/scripts/session-switcher.sh" "$client"
    open_popup "sessions" "80%" "60%" "" "$session_cmd"
    ;;
  'GIT')
    open_popup "lazygit" "90%" "90%" "$dir" "lazygit"
    ;;
  'ALERT')
    session=$(tmux display-message -p -c "$client" '#{session_name}' 2>/dev/null || true)
    alerts=$(tmux display-message -p -c "$client" '#{session_alerts}' 2>/dev/null || true)
    if [ -n "$session" ] && [ -n "$alerts" ]; then
      window=$(printf '%s' "$alerts" | grep -oE '[0-9]+' | head -n 1 || true)
      if [ -n "$window" ]; then
        tmux select-window -t "${session}:${window}" 2>/dev/null || true
      fi
    fi
    ;;
  'CPU' | 'RAM')
    open_popup "btop" "90%" "90%" "$dir" "btop"
    ;;
  'BATT')
    if command -v pmset >/dev/null 2>&1; then
      msg=$(pmset -g batt 2>/dev/null | tail -n 1 | tr '\t' ' ' | sed 's/^ *//')
      msg=${msg//%/%%}
      [ -n "$msg" ] && tmux display-message -c "$client" "Battery: $msg"
    fi
    ;;
  'DOCKER')
    open_popup "lazydocker" "90%" "90%" "" "lazydocker"
    ;;
  'KUBE')
    open_popup "k9s" "90%" "90%" "" "k9s"
    ;;
  *)
    exit 0
    ;;
esac

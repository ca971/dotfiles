#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_restore-process-wait.sh
# @description Wait for restored shells before restoring running tmux
#              processes.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# restore-process-wait.sh — wait for restored shells before process restoration
# ==============================================================================
# tmux-resurrect sends process commands with send-keys immediately after the
# panes are created. If the shell has not reached its prompt yet, the keys can
# be lost (notably nvim). This hook delays only when the saved layout contains
# a real process to restore; the transient tmux client used by tks is ignored.
# ==============================================================================

set -u

wait=$(tmux show-options -gqv @resurrect-process-wait 2>/dev/null || true)
[ -n "$wait" ] || wait=3

save_dir=$(tmux show-options -gqv @resurrect-dir 2>/dev/null || true)
if [ -z "$save_dir" ]; then
  if [ -d "$HOME/.tmux/resurrect" ]; then
    save_dir="$HOME/.tmux/resurrect"
  else
    save_dir="${XDG_DATA_HOME:-$HOME/.local/share}/tmux/resurrect"
  fi
fi

# Match the plugin's handling of ~ and $HOME in @resurrect-dir.
case "$save_dir" in
  '~'*) save_dir="$HOME${save_dir#\~}" ;;
  '$HOME'*) save_dir="$HOME${save_dir#\$HOME}" ;;
esac

last="$save_dir/last"
[ -f "$last" ] || exit 0

if awk -F '\t' '
  /^pane/ && $10 != "tmux" && $11 !~ /^:$/ { found = 1 }
  END { exit(found ? 0 : 1) }
' "$last"; then
  sleep "$wait"
fi

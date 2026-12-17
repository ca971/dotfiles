#!/usr/bin/env bash
# Remove old tmux pane logs and keep the state tree private.

set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/tmux"
log_dir="$state_dir/logs"
retention="${1:-}"

if [ -z "$retention" ]; then
  retention=$(tmux show-options -gv @logging-retention-days 2>/dev/null || true)
fi
case "$retention" in
  '' | *[!0-9]*) retention=7 ;;
esac

mkdir -p "$log_dir"
chmod 700 "$state_dir" "$log_dir" 2>/dev/null || true
find "$log_dir" -type f -mtime +"$retention" -delete 2>/dev/null || true
find "$log_dir" -type f -exec chmod 600 {} + 2>/dev/null || true

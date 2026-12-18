#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_battery-remain.sh
# @description Statusline segment that reports battery time remaining while
#              discharging or charging.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# battery-remain.sh — statusline suffix: battery time remaining
# ==============================================================================
# Shows " ~H:MM" only while the battery is actively discharging or charging.
# tmux-battery's own #{battery_remain} emits a bare "~" for "AC attached; not
# charging", so this wrapper keeps the segment clean.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
source "$SCRIPT_DIR/status-cache.sh"

cache_ttl=15

if cache_get battery_remain "$cache_ttl"; then
  exit 0
fi

suffix=""
if command -v pmset >/dev/null 2>&1; then
  line=$(pmset -g batt 2>/dev/null | tail -n 1)
  state=$(printf '%s' "$line" | awk -F';' '{gsub(/^ +| +$/, "", $2); print $2}')

  case "$state" in
    *discharging* | *charging*)
      time=$(printf '%s' "$line" | grep -oE '[0-9]{1,2}:[0-9]{2}' | head -n 1 || true)
      if [ -n "$time" ]; then
        suffix=" ~${time}"
      fi
      ;;
  esac
fi

cache_put battery_remain "$suffix"
printf '%s' "$suffix"

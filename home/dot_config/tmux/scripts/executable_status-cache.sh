#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_status-cache.sh
# @description TTL cache helper used by tmux statusline scripts.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# status-cache.sh — tiny TTL cache for statusline helper scripts (sourced)
# ==============================================================================
# Cache files live under ${XDG_CACHE_HOME:-$HOME/.cache}/tmux/status.  A cache
# file stores a Unix timestamp on the first line and the cached segment (which
# may be empty) on the second.
#
# cache_get NAME TTL
#   Prints the cached value and returns 0 when the entry is fresh.
#   Returns 1 when the entry is missing, invalid or stale.
#
# cache_put NAME VALUE
#   Atomically writes VALUE with the current timestamp.
# ==============================================================================

__status_cache_root() {
  printf '%s' "${XDG_CACHE_HOME:-$HOME/.cache}/tmux/status"
}

__status_cache_file() {
  printf '%s/%s' "$(__status_cache_root)" "$1"
}

cache_get() {
  local name="$1" ttl="$2" file ts now

  file="$(__status_cache_file "$name")"
  [ -f "$file" ] || return 1
  IFS= read -r ts <"$file" || return 1
  case "$ts" in
    '' | *[!0-9]*) return 1 ;;
  esac

  now=$(date +%s)
  [ $((now - ts)) -lt "$ttl" ] || return 1

  tail -n +2 "$file"
}

cache_put() {
  local name="$1" value="$2" file tmp now

  file="$(__status_cache_file "$name")"
  tmp="${file}.$$"
  now=$(date +%s)
  mkdir -p "$(__status_cache_root)"
  {
    printf '%s\n' "$now"
    printf '%s\n' "$value"
  } >"$tmp"
  mv -f "$tmp" "$file"
}

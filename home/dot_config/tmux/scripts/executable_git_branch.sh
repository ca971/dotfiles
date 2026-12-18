#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/tmux/scripts/executable_git_branch.sh
# @description Cached statusline segment for the current Git branch and
#              dirty state.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         home/dot_config/tmux/tmux.conf
# ═══════════════════════════════════════════════════════════════════════════

# ==============================================================================
# git_branch.sh — statusline segment: git branch + upstream/dirty state
# ==============================================================================
# Output is one of:
#    <branch> [↑N] [↓N] [●N]   (inside a repository)
#   󰉋 <dirname>                 (outside a repository)
#
# Dirty count covers tracked files only, matching the previous statusline
# behaviour.  The segment turns amber when there are changes.
#
# Usage:
#   git_branch.sh            # reads the active pane path from tmux
#   git_branch.sh /some/dir  # explicit directory (handy for testing)
# ==============================================================================

set -u

script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
. "$script_dir/status-cache.sh"

dir="${1:-}"

if [ -z "$dir" ]; then
  dir=$(tmux display-message -p '#{pane_current_path}' 2>/dev/null || true)
fi
[ -n "$dir" ] || dir="$PWD"
[ -d "$dir" ] || dir="$PWD"

cache_key=$(printf '%s' "$dir" | cksum | awk '{print $1}')
if cache_get "git-branch-${cache_key}" 15; then
  exit 0
fi

case "$dir" in
  "$HOME") label="~" ;;
  /) label="/" ;;
  *) label=$(basename "$dir") ;;
esac

icon="󰉋"
style=""
extra=""
ahead=0
behind=0
changes=0

if git_info=$(git --no-optional-locks -C "$dir" status --porcelain=v2 --branch --untracked-files=no 2>/dev/null); then
  icon=""

  parsed=$(
    printf '%s\n' "$git_info" | awk '
      $1 == "#" && $2 == "branch.head" { head = $3 }
      $1 == "#" && $2 == "branch.oid"  { oid = $3 }
      $1 == "#" && $2 == "branch.ab" {
        sub(/^\+/, "", $3)
        sub(/^-/, "", $4)
        ahead = $3
        behind = $4
      }
      $1 != "#" { changes++ }
      END {
        printf "%s %s %s %s %d\n",
          (head == "" ? "-" : head),
          (oid == "" ? "-" : oid),
          ahead + 0,
          behind + 0,
          changes + 0
      }
    '
  )

  # shellcheck disable=SC2086
  set -- $parsed
  head=${1:--}
  oid=${2:--}
  ahead=${3:-0}
  behind=${4:-0}
  changes=${5:-0}

  if [ "$head" = "(detached)" ] || [ "$head" = "-" ]; then
    if [ -n "$oid" ] && [ "$oid" != "-" ] && [ "$oid" != "(initial)" ]; then
      label=$(printf '%s' "$oid" | cut -c1-7)
    else
      label="detached"
    fi
  else
    label="$head"
  fi

  if [ "$ahead" -gt 0 ]; then
    extra="${extra} ↑${ahead}"
  fi
  if [ "$behind" -gt 0 ]; then
    extra="${extra} ↓${behind}"
  fi
  if [ "$changes" -gt 0 ]; then
    if [ "$changes" -gt 99 ]; then
      extra="${extra} ●99+"
    else
      extra="${extra} ●${changes}"
    fi
    style="#[fg=#e0af68]"
  fi
fi

# Keep the segment compact so long branch names never push the statusline.
if [ "${#label}" -gt 22 ]; then
  label=$(printf '%s' "$label" | cut -c1-22)
fi

output=$(printf '%s%s %s%s' "$style" "$icon" "$label" "$extra")
cache_put "git-branch-${cache_key}" "$output"
printf '%s' "$output"

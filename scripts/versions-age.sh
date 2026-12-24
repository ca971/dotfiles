#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/versions-age.sh
# @description Report the age of the versions snapshot and warn when the
#              update review is overdue.
# @author      ca971
# @license     MIT
# @since       2026-12-24
# @see         docs/UPDATE-REVIEW.md, justfile
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
snapshot="$repo_dir/manifests/versions.snapshot.txt"
warn_days="${1:-90}"

if [ ! -f "$snapshot" ]; then
  printf '%s\n' 'versions snapshot: missing' >&2
  exit 1
fi

epoch=$(git -C "$repo_dir" log -1 --format=%ct -- manifests/versions.snapshot.txt 2>/dev/null || true)
if [ -z "$epoch" ]; then
  printf '%s\n' 'versions snapshot: no git history (age unknown)'
  exit 0
fi

days=$((($(date +%s) - epoch) / 86400))
printf 'versions snapshot: %s (%s days old)\n' \
  "$(git -C "$repo_dir" log -1 --format=%cs -- manifests/versions.snapshot.txt)" "$days"
if [ "$days" -gt "$warn_days" ]; then
  printf 'versions snapshot is older than %s days; run just versions-snapshot after the update review\n' "$warn_days"
fi

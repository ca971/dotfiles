#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-ai-memory.sh
# @description Create, verify, prune and restore the encrypted AI backup
#              managed by scripts/backup.py and definitions/backup.toml.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         scripts/backup.py, definitions/backup.toml, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo="$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)"

run_engine() {
  local rc
  if sh "$repo/scripts/run-python.sh" "$repo/scripts/backup.py" "$@"; then
    return 0
  else
    rc=$?
    "$repo/bin/backup-alert.sh" "AI backup command failed: $* (exit $rc)" || true
    return "$rc"
  fi
}

case "${1:-}" in
  backup | prune | status | list | restore)
    run_engine "$@"
    ;;
  *)
    run_engine backup "$@"
    ;;
esac

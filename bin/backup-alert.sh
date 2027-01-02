#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-alert.sh
# @description Best-effort notification for backup/drill failures. Uses a
#              desktop notification when available and an optional webhook.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-ai-memory.sh, bin/backup-local-overrides.sh,
#              bin/backup-drill.sh, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

title="${BACKUP_ALERT_TITLE:-dotfiles backup}"
message="${*:-backup failed}"

printf 'backup-alert: %s: %s\n' "$title" "$message" >&2

if [[ -n "${BACKUP_ALERT_WEBHOOK:-}" ]] && command -v curl >/dev/null 2>&1; then
  curl -fsS --max-time 10 -X POST -H 'Content-Type: text/plain' \
    --data "$title: $message" "$BACKUP_ALERT_WEBHOOK" >/dev/null 2>&1 || true
fi

if command -v osascript >/dev/null 2>&1; then
  osascript \
    -e 'on run argv' \
    -e 'display notification (item 2 of argv) with title (item 1 of argv)' \
    -e 'end run' "$title" "$message" >/dev/null 2>&1 || true
elif command -v notify-send >/dev/null 2>&1; then
  notify-send "$title" "$message" >/dev/null 2>&1 || true
fi

exit 0

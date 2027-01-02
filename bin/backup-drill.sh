#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-drill.sh
# @description Run non-destructive restore drills for the AI and local-overrides
#              pCloud backups using the recovery age identity by default.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-ai-memory.sh, bin/restore-local-overrides.sh,
#              scripts/backup-health.py, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

home="${HOME:?}"
script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
state_file="${BACKUP_DRILL_STATE_FILE:-$home/.local/state/dotfiles/backup/last-drill.json}"
if_due_days=""

if [[ -n "${AGE_IDENTITY:-}" ]]; then
  identity="$AGE_IDENTITY"
elif [[ -f "$home/.config/age/dotfiles-recovery.txt" ]]; then
  identity="$home/.config/age/dotfiles-recovery.txt"
else
  identity="$home/.config/age/dotfiles-yubikey.txt"
fi

fail() {
  printf 'backup-drill: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: backup-drill.sh [options]

  --if-due-days N   skip when the last successful drill is younger than N days
  -h, --help        show this help

Environment:
  AGE_IDENTITY      identity used for decrypting the drill (default:
                    ~/.config/age/dotfiles-recovery.txt, then the YubiKey identity)
USAGE
}

while (($#)); do
  case "$1" in
    --if-due-days)
      [[ $# -ge 2 ]] || fail '--if-due-days needs a value'
      if_due_days="$2"
      shift 2
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      fail "unknown argument: $1 (try --help)"
      ;;
  esac
done

if [[ -n "$if_due_days" ]] && ! [[ "$if_due_days" =~ ^[0-9]+$ ]]; then
  fail '--if-due-days must be a non-negative integer'
fi

if [[ -n "$if_due_days" && -s "$state_file" ]]; then
  if python3 - "$state_file" "$if_due_days" <<'PY'
import json
import sys
from datetime import UTC, datetime

path, days = sys.argv[1], float(sys.argv[2])
try:
    state = json.load(open(path, encoding="utf-8"))
    if not state.get("ok"):
        raise ValueError("last drill failed")
    checked = datetime.fromisoformat(state["checked_at"].replace("Z", "+00:00"))
    if checked.tzinfo is None:
        checked = checked.replace(tzinfo=UTC)
    age = (datetime.now(UTC) - checked).total_seconds()
except Exception:
    sys.exit(1)
sys.exit(0 if age < days * 86400 else 1)
PY
  then
    printf 'backup-drill: skipped (last successful drill is recent)\n'
    exit 0
  fi
fi

[[ -f "$identity" ]] || fail "missing age identity: $identity"
command -v age >/dev/null 2>&1 || fail 'age is required'
[[ -x "$repo/bin/backup-ai-memory.sh" ]] || fail "missing $repo/bin/backup-ai-memory.sh"
[[ -x "$repo/bin/restore-local-overrides.sh" ]] ||
  fail "missing $repo/bin/restore-local-overrides.sh"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-backup-drill.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT

ai_ok=false
local_ok=false
if AGE_IDENTITY="$identity" "$repo/bin/backup-ai-memory.sh" restore --drill \
  >"$tmp/ai.log" 2>&1; then
  ai_ok=true
fi
if AGE_IDENTITY="$identity" "$repo/bin/restore-local-overrides.sh" --drill \
  >"$tmp/local.log" 2>&1; then
  local_ok=true
fi

printf '%s\n' '--- AI restore drill ---'
cat "$tmp/ai.log"
printf '%s\n' '--- local overrides restore drill ---'
cat "$tmp/local.log"

checked_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
ok=false
if [[ "$ai_ok" == true && "$local_ok" == true ]]; then
  ok=true
fi

mkdir -p "$(dirname "$state_file")"
tmp_state="${state_file}.tmp.$$"
printf '{\n  "checked_at": "%s",\n  "ok": %s,\n  "ai": %s,\n  "local": %s\n}\n' \
  "$checked_at" "$ok" "$ai_ok" "$local_ok" >"$tmp_state"
mv -- "$tmp_state" "$state_file"
chmod 600 "$state_file"

if [[ "$ok" == true ]]; then
  printf 'backup-drill: OK (AI and local restore drills passed)\n'
  exit 0
fi

printf 'backup-drill: FAILED (ai=%s local=%s)\n' "$ai_ok" "$local_ok" >&2
"$script_dir/backup-alert.sh" "restore drill failed (ai=$ai_ok local=$local_ok)" || true
exit 1

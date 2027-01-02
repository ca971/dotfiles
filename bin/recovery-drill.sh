#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/recovery-drill.sh
# @description Simulate total loss: restore local overrides and AI config/state
#              from pCloud into a temporary home using the recovery identity.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/recover.sh, bin/backup-drill.sh, docs/QUICKSTART.md
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail
umask 077

home="${HOME:?}"
script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
state_file="${RECOVERY_DRILL_STATE_FILE:-$home/.local/state/dotfiles/backup/last-recovery-drill.json}"
if_due_days=""
if [[ -n "${AGE_IDENTITY:-}" ]]; then
  identity="$AGE_IDENTITY"
elif [[ -f "$home/.config/age/dotfiles-recovery.txt" ]]; then
  identity="$home/.config/age/dotfiles-recovery.txt"
else
  identity="$home/.config/age/dotfiles-yubikey.txt"
fi

fail() {
  printf 'recovery-drill: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: recovery-drill.sh [options]

  --identity FILE   age identity (default: recovery key, else YubiKey)
  --if-due-days N   skip when the last successful full drill is younger than N days
  -h, --help        show this help

Restores the newest local-overrides and AI config/state runs into a temporary
home, verifies local overrides against the live local/ when present, and
removes the temporary tree. The live home is never modified.
USAGE
}

while (($#)); do
  case "$1" in
    --identity)
      [[ $# -ge 2 ]] || fail '--identity needs a path'
      identity="$2"
      shift 2
      ;;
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
        raise ValueError("last full recovery drill failed")
    checked = datetime.fromisoformat(state["checked_at"].replace("Z", "+00:00"))
    if checked.tzinfo is None:
        checked = checked.replace(tzinfo=UTC)
    age = (datetime.now(UTC) - checked).total_seconds()
except Exception:
    sys.exit(1)
sys.exit(0 if age < days * 86400 else 1)
PY
  then
    printf 'recovery-drill: skipped (last successful full drill is recent)\n'
    exit 0
  fi
fi

[[ -f "$identity" ]] || fail "missing age identity: $identity"
[[ -x "$repo/bin/restore-local-overrides.sh" ]] ||
  fail "missing $repo/bin/restore-local-overrides.sh"
[[ -x "$repo/bin/backup-ai-memory.sh" ]] ||
  fail "missing $repo/bin/backup-ai-memory.sh"

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-recovery-drill.XXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
ai_target="$tmp/ai"
local_target="$tmp/local"

local_ok=false
ai_ok=false
if AGE_IDENTITY="$identity" "$repo/bin/restore-local-overrides.sh" \
  --target "$local_target" >"$tmp/local.log" 2>&1; then
  local_ok=true
fi
if AGE_IDENTITY="$identity" "$repo/bin/backup-ai-memory.sh" restore \
  --target "$ai_target" >"$tmp/ai.log" 2>&1; then
  ai_ok=true
fi

printf '%s\n' '--- full recovery: local overrides ---'
cat "$tmp/local.log"
printf '%s\n' '--- full recovery: AI config/state ---'
cat "$tmp/ai.log"

local_files=0
ai_files=0
if [[ "$local_ok" == true ]]; then
  local_files="$(find "$local_target" -type f 2>/dev/null | wc -l | tr -d ' ')"
  if [[ -d "$repo/local" ]]; then
    diff -r "$repo/local" "$local_target" >/dev/null ||
      fail 'restored local overrides differ from the live local/'
  fi
fi
if [[ "$ai_ok" == true ]]; then
  ai_files="$(find "$ai_target" -type f 2>/dev/null | wc -l | tr -d ' ')"
fi

ok=false
if [[ "$local_ok" == true && "$ai_ok" == true && "$local_files" -gt 0 && "$ai_files" -gt 0 ]]; then
  ok=true
fi

checked_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
mkdir -p "$(dirname "$state_file")"
tmp_state="${state_file}.tmp.$$"
printf '{\n  "checked_at": "%s",\n  "ok": %s,\n  "ai": %s,\n  "local": %s,\n  "ai_files": %s,\n  "local_files": %s\n}\n' \
  "$checked_at" "$ok" "$ai_ok" "$local_ok" "$ai_files" "$local_files" >"$tmp_state"
mv -- "$tmp_state" "$state_file"
chmod 600 "$state_file"

if [[ "$ok" == true ]]; then
  printf 'recovery-drill: OK (local=%s files, ai=%s files)\n' "$local_files" "$ai_files"
  exit 0
fi

printf 'recovery-drill: FAILED (ai=%s local=%s)\n' "$ai_ok" "$local_ok" >&2
"$script_dir/backup-alert.sh" "full recovery drill failed (ai=$ai_ok local=$local_ok)" || true
exit 1

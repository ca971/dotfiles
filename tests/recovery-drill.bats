#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/recovery-drill.bats
# @description Bats checks for the temporary-home total-loss recovery drill.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/recovery-drill.sh, docs/QUICKSTART.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_fake_recovery_drill_repo() {
  mkdir -p "$tmp/recovery-repo/bin" "$tmp/recovery-repo/local"
  printf 'live-local\n' >"$tmp/recovery-repo/local/local.env"
  cat >"$tmp/recovery-repo/bin/restore-local-overrides.sh" <<'STUB'
#!/bin/sh
target=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --target) target="$2"; shift 2 ;;
    *) shift ;;
  esac
done
mkdir -p "$target"
printf 'live-local\n' >"$target/local.env"
printf 'local:%s\n' "${AGE_IDENTITY:-}" >> "$RECOVERY_DRILL_LOG"
exit "${FAKE_LOCAL_RC:-0}"
STUB
  cat >"$tmp/recovery-repo/bin/backup-ai-memory.sh" <<'STUB'
#!/bin/sh
target=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --target) target="$2"; shift 2 ;;
    *) shift ;;
  esac
done
mkdir -p "$target/.config/demo"
printf 'ai-data\n' >"$target/.config/demo/config.txt"
printf 'ai:%s\n' "${AGE_IDENTITY:-}" >> "$RECOVERY_DRILL_LOG"
exit "${FAKE_AI_RC:-0}"
STUB
  chmod +x "$tmp/recovery-repo/bin/"*
  printf 'recovery\n' >"$tmp/recovery"
}

@test "recovery drill restores local and AI into a temporary home" {
  _fake_recovery_drill_repo
  run env HOME="$tmp" DOTFILES_DIR="$tmp/recovery-repo" \
    AGE_IDENTITY="$tmp/recovery" RECOVERY_DRILL_LOG="$tmp/recovery.log" \
    RECOVERY_DRILL_STATE_FILE="$tmp/recovery-drill.json" \
    "$repo/bin/recovery-drill.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"recovery-drill: OK"* ]]
  grep -q "local:$tmp/recovery" "$tmp/recovery.log"
  grep -q "ai:$tmp/recovery" "$tmp/recovery.log"
  python3 - "$tmp/recovery-drill.json" <<'PY'
import json
import sys

state = json.load(open(sys.argv[1], encoding="utf-8"))
assert state["ok"] is True
assert state["local"] is True and state["ai"] is True
assert state["local_files"] == 1 and state["ai_files"] == 1
PY

  run env HOME="$tmp" DOTFILES_DIR="$tmp/recovery-repo" \
    AGE_IDENTITY="$tmp/recovery" RECOVERY_DRILL_LOG="$tmp/recovery.log" \
    RECOVERY_DRILL_STATE_FILE="$tmp/recovery-drill.json" \
    "$repo/bin/recovery-drill.sh" --if-due-days 7
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipped (last successful full drill is recent)"* ]]
}

@test "recovery drill fails and alerts when a restore fails" {
  _fake_recovery_drill_repo
  run env HOME="$tmp" DOTFILES_DIR="$tmp/recovery-repo" \
    AGE_IDENTITY="$tmp/recovery" RECOVERY_DRILL_LOG="$tmp/recovery.log" \
    RECOVERY_DRILL_STATE_FILE="$tmp/recovery-drill.json" \
    FAKE_AI_RC=1 "$repo/bin/recovery-drill.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"recovery-drill: FAILED"* ]]
  [[ "$output" == *"backup-alert:"* ]]
  python3 - "$tmp/recovery-drill.json" <<'PY'
import json
import sys

state = json.load(open(sys.argv[1], encoding="utf-8"))
assert state["ok"] is False
assert state["ai"] is False
assert state["local"] is True
PY
}

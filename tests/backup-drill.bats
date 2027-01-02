#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/backup-drill.bats
# @description Bats checks for automated restore drills and their timer.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         bin/backup-drill.sh, scripts/install-backup-drill-schedule.sh
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_fake_drill_repo() {
  mkdir -p "$tmp/fake-repo/bin"
  cat >"$tmp/fake-repo/bin/backup-ai-memory.sh" <<'STUB'
#!/bin/sh
printf 'ai:%s\n' "${AGE_IDENTITY:-}" >> "$DRILL_LOG"
printf 'restore: ai-config/2027-01-02T14-00-00+0100: 2 entries (verified)\n'
exit "${FAKE_AI_RC:-0}"
STUB
  cat >"$tmp/fake-repo/bin/restore-local-overrides.sh" <<'STUB'
#!/bin/sh
printf 'local:%s\n' "${AGE_IDENTITY:-}" >> "$DRILL_LOG"
printf 'restore drill: OK (3 files match %s)\n' "$DOTFILES_DIR/local"
exit "${FAKE_LOCAL_RC:-0}"
STUB
  chmod +x "$tmp/fake-repo/bin/backup-ai-memory.sh" \
    "$tmp/fake-repo/bin/restore-local-overrides.sh"
  printf 'recovery-identity\n' >"$tmp/recovery"
}

@test "backup drill runs AI and local drills with the recovery identity and records success" {
  _fake_drill_repo
  run env DOTFILES_DIR="$tmp/fake-repo" AGE_IDENTITY="$tmp/recovery" \
    BACKUP_DRILL_STATE_FILE="$tmp/drill.json" DRILL_LOG="$tmp/drill.log" \
    "$repo/bin/backup-drill.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"backup-drill: OK"* ]]
  grep -q "ai:$tmp/recovery" "$tmp/drill.log"
  grep -q "local:$tmp/recovery" "$tmp/drill.log"
  python3 - "$tmp/drill.json" <<'PY'
import json
import sys

state = json.load(open(sys.argv[1], encoding="utf-8"))
assert state["ok"] is True
assert state["ai"] is True
assert state["local"] is True
PY

  run env DOTFILES_DIR="$tmp/fake-repo" AGE_IDENTITY="$tmp/recovery" \
    BACKUP_DRILL_STATE_FILE="$tmp/drill.json" DRILL_LOG="$tmp/drill.log" \
    "$repo/bin/backup-drill.sh" --if-due-days 7
  [ "$status" -eq 0 ]
  [[ "$output" == *"skipped"* ]]
}

@test "backup drill records failure and alerts when a drill fails" {
  _fake_drill_repo
  run env DOTFILES_DIR="$tmp/fake-repo" AGE_IDENTITY="$tmp/recovery" \
    BACKUP_DRILL_STATE_FILE="$tmp/drill.json" DRILL_LOG="$tmp/drill.log" \
    FAKE_AI_RC=1 "$repo/bin/backup-drill.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"backup-drill: FAILED"* ]]
  [[ "$output" == *"backup-alert:"* ]]
  python3 - "$tmp/drill.json" <<'PY'
import json
import sys

state = json.load(open(sys.argv[1], encoding="utf-8"))
assert state["ok"] is False
assert state["ai"] is False
assert state["local"] is True
PY
}

@test "backup drill schedule dry-run emits a weekly timer" {
  run "$repo/scripts/install-backup-drill-schedule.sh" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"bin/backup-drill-all.sh --if-due-days 7"* ]]
  if [ "$(uname -s)" = "Darwin" ]; then
    [[ "$output" == *"local.dotfiles.backup-drill"* ]]
    [[ "$output" == *"<key>Weekday</key><integer>0</integer>"* ]]
    [[ "$output" == *"<key>Hour</key><integer>12</integer>"* ]]
    [[ "$output" == *"<key>Minute</key><integer>0</integer>"* ]]
    [[ "$output" == *"<key>RunAtLoad</key><true/>"* ]]
  else
    [[ "$output" == *"Description=Encrypted backup restore drill"* ]]
    [[ "$output" == *"OnCalendar=Sun *-*-* 12:00:00"* ]]
    [[ "$output" == *"Persistent=true"* ]]
  fi
}

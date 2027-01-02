#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/backup-health.bats
# @description Bats checks for the backup freshness report and its alerting.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         scripts/backup-health.py, bin/backup-alert.sh, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_write_health_state() {
  local mode="$1"
  mkdir -p "$HOME/.local/state/dotfiles/backup" "$HOME/.local/state/dotfiles/local-backup"
  python3 - "$HOME" "$mode" <<'PY'
import json
import sys
from datetime import UTC, datetime, timedelta
from pathlib import Path

home = Path(sys.argv[1])
mode = sys.argv[2]
now = datetime.now(UTC)


def stamp(moment: datetime) -> str:
    return moment.astimezone().strftime("%Y-%m-%dT%H-%M-%S%z")


ai_age = 30 if mode == "stale" else 1
local_age = 30 if mode == "stale" else 1
(home / ".local/state/dotfiles/backup/status.json").write_text(
    json.dumps({"last_run": stamp(now - timedelta(hours=ai_age)), "datasets": {}}),
    encoding="utf-8",
)
(home / ".local/state/dotfiles/local-backup/last-success").write_text(
    stamp(now - timedelta(hours=local_age)) + "\n", encoding="utf-8"
)
drill_path = home / ".local/state/dotfiles/backup/last-drill.json"
if mode == "missing-drill":
    drill_path.unlink(missing_ok=True)
    sys.exit(0)
drill_age = 10 if mode == "stale" else 1
drill_ok = mode != "failed-drill"
drill_path.write_text(
    json.dumps(
        {
            "checked_at": (now - timedelta(days=drill_age))
            .isoformat()
            .replace("+00:00", "Z"),
            "ok": drill_ok,
            "ai": drill_ok,
            "local": drill_ok,
        }
    ),
    encoding="utf-8",
)
PY
}

@test "backup-health reports fresh AI/local backups and a recent successful drill" {
  _write_health_state healthy
  run python3 "$repo/scripts/backup-health.py" --json
  [ "$status" -eq 0 ]
  printf '%s' "$output" | python3 -c '
import json, sys
report = json.load(sys.stdin)
assert report["ok"] is True
assert report["ai"]["ok"] is True
assert report["local"]["ok"] is True
assert report["drill"]["ok"] is True
'
  run python3 "$repo/scripts/backup-health.py"
  [ "$status" -eq 0 ]
  [[ "$output" == *"backup-health: OK"* ]]
  [[ "$output" == *"ai    OK"* ]]
}

@test "backup-health detects stale backups and missing or failed drills" {
  _write_health_state stale
  run python3 "$repo/scripts/backup-health.py"
  [ "$status" -ne 0 ]
  [[ "$output" == *"backup-health: DEGRADED"* ]]
  [[ "$output" == *"older than"* ]]

  _write_health_state missing-drill
  run python3 "$repo/scripts/backup-health.py" --warn-only
  [ "$status" -eq 0 ]
  [[ "$output" == *"no restore drill yet"* ]]

  _write_health_state failed-drill
  run python3 "$repo/scripts/backup-health.py"
  [ "$status" -ne 0 ]
  [[ "$output" == *"last restore drill failed"* ]]
}

@test "backup-health --alert sends a desktop notification when degraded" {
  _write_health_state failed-drill
  mkdir -p "$tmp/bin"
  cat >"$tmp/bin/osascript" <<'STUB'
#!/bin/sh
printf '%s\n' "$*" >> "$ALERT_LOG"
STUB
  chmod +x "$tmp/bin/osascript"
  run env PATH="$tmp/bin:$PATH" ALERT_LOG="$tmp/alert.log" \
    python3 "$repo/scripts/backup-health.py" --alert
  [ "$status" -ne 0 ]
  [[ "$output" == *"backup-alert:"* ]]
  grep -q "backup health is degraded" "$tmp/alert.log"
}

@test "backup-health --check-timers verifies all four scheduled timers" {
  _write_health_state healthy
  mkdir -p "$HOME/Library/LaunchAgents" "$HOME/.config/systemd/user"
  for name in local.dotfiles.backup-ai local.dotfiles.backup-ai-prune \
    local.dotfiles.backup-local local.dotfiles.backup-drill; do
    : >"$HOME/Library/LaunchAgents/$name.plist"
  done
  for name in dotfiles-backup-ai dotfiles-backup-ai-prune \
    dotfiles-backup-local dotfiles-backup-drill; do
    : >"$HOME/.config/systemd/user/$name.timer"
  done

  run python3 "$repo/scripts/backup-health.py" --check-timers --json
  [ "$status" -eq 0 ]
  printf '%s' "$output" | python3 -c '
import json, sys
report = json.load(sys.stdin)
assert report["timers"]["ok"] is True
'

  if [ "$(uname -s)" = "Darwin" ]; then
    rm "$HOME/Library/LaunchAgents/local.dotfiles.backup-local.plist"
  else
    rm "$HOME/.config/systemd/user/dotfiles-backup-local.timer"
  fi
  run python3 "$repo/scripts/backup-health.py" --check-timers
  [ "$status" -ne 0 ]
  [[ "$output" == *"local:"* ]]
}

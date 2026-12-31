#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/local-backup.bats
# @description Bats checks for the encrypted local overrides backup and the
#              restore drill (bin/backup-local-overrides.sh,
#              bin/restore-local-overrides.sh).
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         docs/LOCAL-BACKUP.md, bin/backup-local-overrides.sh
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_local_backup_fixture() {
  mkdir -p "$HOME/.config/age" "$tmp/fake-repo/local" "$tmp/backups"
  age-keygen -o "$HOME/.config/age/dotfiles-yubikey.txt" >/dev/null 2>&1
  chmod 600 "$HOME/.config/age/dotfiles-yubikey.txt"
  printf 'export FOO=bar\n' >"$tmp/fake-repo/local/local.env"
  printf 'secret-value\n' >"$tmp/fake-repo/local/secrets.zsh"
  printf 'Host example\n' >"$tmp/fake-repo/local/ssh_config_personal.conf"
  chmod 600 "$tmp/fake-repo/local/"*
}

@test "local overrides backup round-trips and the restore drill verifies" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  command -v age-keygen >/dev/null 2>&1 || skip "age-keygen is not installed"
  _local_backup_fixture

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/backup-local-overrides.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"local overrides backup written"* ]]
  archive=$(find "$tmp/backups" -name 'local-overrides-*.tar.gz.age' -type f | head -1)
  [ -n "$archive" ]
  [ -f "$archive.sha256" ]
  [ "$(find "$tmp/backups" -name '*.tmp.*' | wc -l | tr -d ' ')" -eq 0 ]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --drill
  [ "$status" -eq 0 ]
  [[ "$output" == *"restore drill: OK"* ]]
  [[ "$output" == *"3 files"* ]]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --dry-run
  [ "$status" -eq 0 ]
  [[ "$output" == *"would restore 3 files"* ]]
  [[ "$output" == *"local/secrets.zsh"* ]]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --target "$tmp/restored"
  [ "$status" -eq 0 ]
  diff -r "$tmp/fake-repo/local" "$tmp/restored"
  run python3 -c 'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777))' \
    "$tmp/restored/secrets.zsh"
  [ "$output" = "0o600" ]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --target "$tmp/restored"
  [ "$status" -ne 0 ]
  [[ "$output" == *"not empty"* ]]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --target "$tmp/restored" --force
  [ "$status" -eq 0 ]
  [ -n "$(find "$tmp" -maxdepth 1 -name 'restored.bak.*' -type d | head -1)" ]
  diff -r "$tmp/fake-repo/local" "$tmp/restored"
}

@test "restore-local detects tampering and a missing backup" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  command -v age-keygen >/dev/null 2>&1 || skip "age-keygen is not installed"
  _local_backup_fixture

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --drill
  [ "$status" -ne 0 ]
  [[ "$output" == *"no local-overrides backup found"* ]]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/backup-local-overrides.sh"
  [ "$status" -eq 0 ]
  archive=$(find "$tmp/backups" -name 'local-overrides-*.tar.gz.age' -type f | head -1)

  printf 'tamper' >>"$archive"
  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --drill
  [ "$status" -ne 0 ]
  [[ "$output" == *"checksum mismatch"* ]]
}

@test "local overrides backup includes nested terminal overrides" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  command -v age-keygen >/dev/null 2>&1 || skip "age-keygen is not installed"
  _local_backup_fixture
  mkdir -p "$tmp/fake-repo/local/wezterm" "$tmp/fake-repo/local/ghostty"
  chmod 700 "$tmp/fake-repo/local/wezterm" "$tmp/fake-repo/local/ghostty"
  printf 'return {}\n' >"$tmp/fake-repo/local/wezterm/settings.lua"
  printf 'font-size = 14\n' >"$tmp/fake-repo/local/ghostty/99-local.conf"
  chmod 600 "$tmp/fake-repo/local/wezterm/settings.lua" "$tmp/fake-repo/local/ghostty/99-local.conf"

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/backup-local-overrides.sh"
  [ "$status" -eq 0 ]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --drill
  [ "$status" -eq 0 ]
  [[ "$output" == *"5 files"* ]]

  run env DOTFILES_DIR="$tmp/fake-repo" LOCAL_BACKUP_DIR="$tmp/backups" \
    "$repo/bin/restore-local-overrides.sh" --target "$tmp/restored-nested"
  [ "$status" -eq 0 ]
  diff -r "$tmp/fake-repo/local" "$tmp/restored-nested"
  run python3 - "$tmp/restored-nested" <<'PY'
import os
import stat
import sys
from pathlib import Path

root = Path(sys.argv[1])
assert stat.S_IMODE(root.stat().st_mode) == 0o700
for path in root.rglob("*"):
    mode = stat.S_IMODE(path.stat().st_mode)
    if path.is_dir():
        assert mode == 0o700, (path, oct(mode))
    else:
        assert mode == 0o600, (path, oct(mode))
PY
  [ "$status" -eq 0 ]
}

@test "backup retention prunes only old archives and sidecars" {
  mkdir -p "$tmp/backups"
  for stamp in 20261225T000000Z 20261226T000000Z 20261227T000000Z 20261228T000000Z 20261229T000000Z; do
    archive="$tmp/backups/local-overrides-$stamp.tar.gz.age"
    printf 'archive-%s\n' "$stamp" >"$archive"
    printf 'checksum-%s\n' "$stamp" >"$archive.sha256"
  done
  printf 'keep-me\n' >"$tmp/backups/unrelated.txt"
  printf 'keep-me-too\n' >"$tmp/backups/local-overrides-not-an-archive.txt"

  run env LOCAL_BACKUP_DIR="$tmp/backups" "$repo/bin/prune-local-backups.sh" --keep 2
  [ "$status" -eq 0 ]
  [[ "$output" == *"dry-run"* ]]
  [ "$(find "$tmp/backups" -name 'local-overrides-*.tar.gz.age' | wc -l | tr -d ' ')" -eq 5 ]
  [ -f "$tmp/backups/local-overrides-20261225T000000Z.tar.gz.age.sha256" ]

  run env LOCAL_BACKUP_DIR="$tmp/backups" "$repo/bin/prune-local-backups.sh" --keep 2 --yes
  [ "$status" -eq 0 ]
  [[ "$output" == *"kept 2 newest"* ]]
  [ "$(find "$tmp/backups" -name 'local-overrides-*.tar.gz.age' | wc -l | tr -d ' ')" -eq 2 ]
  [ -f "$tmp/backups/local-overrides-20261229T000000Z.tar.gz.age" ]
  [ -f "$tmp/backups/local-overrides-20261228T000000Z.tar.gz.age" ]
  [ ! -e "$tmp/backups/local-overrides-20261227T000000Z.tar.gz.age" ]
  [ ! -e "$tmp/backups/local-overrides-20261227T000000Z.tar.gz.age.sha256" ]
  [ -f "$tmp/backups/unrelated.txt" ]
  [ -f "$tmp/backups/local-overrides-not-an-archive.txt" ]

  run env LOCAL_BACKUP_DIR="$tmp/backups" "$repo/bin/prune-local-backups.sh" --keep 0
  [ "$status" -ne 0 ]
  [[ "$output" == *"positive integer"* ]]
}

@test "backup retention honours a minimum age and the schedule dry-run is safe" {
  mkdir -p "$tmp/backups"
  for stamp in 20261225T000000Z 20261226T000000Z 20261227T000000Z; do
    archive="$tmp/backups/local-overrides-$stamp.tar.gz.age"
    printf 'archive\n' >"$archive"
    printf 'checksum\n' >"$archive.sha256"
    touch -t 202612250000 "$archive"
  done

  run env LOCAL_BACKUP_DIR="$tmp/backups" "$repo/bin/prune-local-backups.sh" --keep 1 --min-age-days 365 --yes
  [ "$status" -eq 0 ]
  [ "$(find "$tmp/backups" -name 'local-overrides-*.tar.gz.age' | wc -l | tr -d ' ')" -eq 3 ]

  run "$repo/scripts/install-backup-prune-schedule.sh" --dry-run --keep 7 --min-age-days 14
  [ "$status" -eq 0 ]
  [[ "$output" == *"--keep 7 --min-age-days 14 --yes"* ]]
}

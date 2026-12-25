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

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/security-rotation.bats
# @description Bats checks for the age/YubiKey/recovery rotation readiness check.
# @author      ca971
# @license     MIT
# @since       2027-01-02
# @see         scripts/security-rotation-check.py, docs/RESILIENCE.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

_rotation_fixture() {
  command -v age-keygen >/dev/null 2>&1 || skip "age-keygen is not installed"
  mkdir -p "$HOME/.config/age" "$tmp/rotation-repo/definitions"
  age-keygen -o "$HOME/.config/age/dotfiles-yubikey.txt" >/dev/null 2>&1
  age-keygen -o "$HOME/.config/age/dotfiles-recovery.txt" >/dev/null 2>&1
  age-keygen -y "$HOME/.config/age/dotfiles-yubikey.txt" \
    >"$HOME/.config/age/dotfiles-yubikey.txt.recipients"
  {
    age-keygen -y "$HOME/.config/age/dotfiles-yubikey.txt"
    age-keygen -y "$HOME/.config/age/dotfiles-recovery.txt"
  } >"$tmp/rotation-repo/definitions/backup-recipients.txt"
  chmod 600 "$HOME/.config/age/"*
}

@test "security rotation check accepts healthy age identities and tracked recovery recipient" {
  _rotation_fixture
  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py" --json
  [ "$status" -eq 0 ]
  printf '%s' "$output" | python3 -c '
import json, sys
report = json.load(sys.stdin)
assert report["ok"] is True
assert report["checks"]["recovery_recipient"]["tracked"] is True
assert report["checks"]["yubikey_recipient_count"]["count"] >= 1
'
}

@test "security rotation check rejects missing recovery recipient and insecure modes" {
  _rotation_fixture
  printf '%s\n' \
    "$(age-keygen -y "$HOME/.config/age/dotfiles-yubikey.txt")" \
    >"$tmp/rotation-repo/definitions/backup-recipients.txt"
  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py"
  [ "$status" -ne 0 ]
  [[ "$output" == *"security-rotation-check: FAILED"* ]]
  [[ "$output" == *"recovery_recipient"* ]]

  chmod 644 "$HOME/.config/age/dotfiles-yubikey.txt"
  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py" --json
  [ "$status" -ne 0 ]
  printf '%s' "$output" | python3 -c '
import json, sys
report = json.load(sys.stdin)
assert report["checks"]["yubikey_identity"]["mode_ok"] is False
'

  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py" --warn-only
  [ "$status" -eq 0 ]
}

@test "security rotation check enforces identity max age when requested" {
  _rotation_fixture
  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py" --max-age-days 30
  [ "$status" -eq 0 ]

  python3 - "$HOME/.config/age/dotfiles-recovery.txt" <<'PY'
import os
import sys
import time

old = time.time() - 40 * 86400
os.utime(sys.argv[1], (old, old))
PY
  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py" --max-age-days 30
  [ "$status" -ne 0 ]
  [[ "$output" == *"recovery_identity_age"* ]]

  run env HOME="$HOME" DOTFILES_DIR="$tmp/rotation-repo" \
    python3 "$repo/scripts/security-rotation-check.py" --max-age-days 30 --warn-only
  [ "$status" -eq 0 ]
}

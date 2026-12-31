#!/usr/bin/env bats
# @file        tests/age-identity.bats
# @description Bats checks for reconstructing the age YubiKey identity from a
#              plugged YubiKey (age-plugin-yubikey --identity/--list).
# @author      ca971
# @license     MIT
# @since       2026-12-31

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-age-identity.XXXXXX")
  mkdir -p "$tmp/bin" "$tmp/home"
  cat >"$tmp/bin/age-plugin-yubikey" <<'SH'
#!/bin/sh
case "$1" in
  --identity)
    printf 'Recipient: age1test\n# Name: test\nAGE-PLUGIN-YUBIKEY-NEW\n'
    ;;
  --list)
    printf '# Serial: 1\nage1testrecipient\n'
    ;;
esac
SH
  chmod +x "$tmp/bin/age-plugin-yubikey"
}

teardown() {
  rm -rf "$tmp"
}

@test "restore-age-identity merges plugged YubiKey identity and recipients" {
  identity="$tmp/home/.config/age/dotfiles-yubikey.txt"
  mkdir -p "$(dirname "$identity")"
  printf 'AGE-PLUGIN-YUBIKEY-OLD\n' >"$identity"
  chmod 600 "$identity"

  run env HOME="$tmp/home" PATH="$tmp/bin:$PATH" DOTFILES_SECRETS_IDENTITY="$identity" \
    "$repo/scripts/restore-age-identity.sh"
  [ "$status" -eq 0 ]
  grep -Fxq 'AGE-PLUGIN-YUBIKEY-OLD' "$identity"
  grep -Fxq 'AGE-PLUGIN-YUBIKEY-NEW' "$identity"
  grep -Fxq 'age1testrecipient' "$identity.recipients"
  run python3 - "$identity" "$identity.recipients" <<'PY'
import os
import sys

for path in sys.argv[1:]:
    assert oct(os.stat(path).st_mode & 0o777) == "0o600", (path, oct(os.stat(path).st_mode & 0o777))
PY
  [ "$status" -eq 0 ]

  run env HOME="$tmp/home" PATH="$tmp/bin:$PATH" DOTFILES_SECRETS_IDENTITY="$identity" \
    "$repo/scripts/restore-age-identity.sh" --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"OK"* ]]
}

@test "restore-age-identity fails clearly without a plugin or YubiKey" {
  run env HOME="$tmp/home" PATH="$tmp/bin:$PATH" DOTFILES_SECRETS_IDENTITY="$tmp/home/.config/age/dotfiles-yubikey.txt" \
    AGE_PLUGIN_YUBIKEY=/nonexistent/age-plugin-yubikey "$repo/scripts/restore-age-identity.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"is not installed"* ]]
}

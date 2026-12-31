#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/restore-age-identity.sh
# @description Rebuild the YubiKey-backed age identity and recipients file from
#              the plugged YubiKey(s) with age-plugin-yubikey. The identity
#              file contains public plugin references, never the PIV private
#              key; the hardware remains the root of trust.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         docs/YUBIKEY.md, docs/SECRETS.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

home="${HOME:?}"
identity="${DOTFILES_SECRETS_IDENTITY:-$home/.config/age/dotfiles-yubikey.txt}"
recipients="${identity}.recipients"
plugin="${AGE_PLUGIN_YUBIKEY:-age-plugin-yubikey}"
check=0

for arg in "$@"; do
  case "$arg" in
    --check) check=1 ;;
    -h | --help)
      printf 'Usage: %s [--check]\n' "${0##*/}"
      printf 'Rebuilds the age YubiKey identity/recipients from connected YubiKeys.\n'
      printf 'Run once per YubiKey to add the backup identity, then run just apply.\n'
      exit 0
      ;;
    *)
      printf 'restore-age-identity: unknown argument: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

identity_count=0
recipient_count=0
if [ -f "$identity" ]; then
  identity_count=$(grep -c '^AGE-PLUGIN-YUBIKEY-' "$identity" 2>/dev/null || true)
fi
if [ -f "$recipients" ]; then
  recipient_count=$(grep -c '^age1' "$recipients" 2>/dev/null || true)
fi

if ((check)); then
  if ((identity_count > 0 && recipient_count > 0)); then
    printf 'restore-age-identity: OK (%d identity line(s), %d recipient(s))\n' "$identity_count" "$recipient_count"
    exit 0
  fi
  printf 'restore-age-identity: missing identity (%d) or recipients (%d)\n' "$identity_count" "$recipient_count" >&2
  exit 1
fi

if ! command -v "$plugin" >/dev/null 2>&1; then
  printf 'restore-age-identity: %s is not installed\n' "$plugin" >&2
  printf 'Install it with: brew install age-plugin-yubikey ykman (or cargo install age-plugin-yubikey)\n' >&2
  printf 'Without a YubiKey, restore %s from Proton Pass, then run just apply.\n' "$identity" >&2
  exit 1
fi

mkdir -p "$(dirname -- "$identity")"
chmod 700 "$(dirname -- "$identity")"
tmp_identity="${identity}.tmp.$$"
tmp_recipients="${recipients}.tmp.$$"
trap 'rm -f -- "$tmp_identity" "$tmp_recipients"' EXIT

{
  [ -f "$identity" ] && grep '^AGE-PLUGIN-YUBIKEY-' "$identity" || true
  "$plugin" --identity 2>/dev/null | grep '^AGE-PLUGIN-YUBIKEY-' || true
} | awk 'NF && !seen[$0]++' >"$tmp_identity"

{
  [ -f "$recipients" ] && grep '^age1' "$recipients" || true
  "$plugin" --list 2>/dev/null | grep '^age1' || true
} | awk 'NF && !seen[$0]++' >"$tmp_recipients"

new_identity_count=$(wc -l <"$tmp_identity" | tr -d ' ')
new_recipient_count=$(wc -l <"$tmp_recipients" | tr -d ' ')
if [ "$new_identity_count" -eq 0 ]; then
  printf 'restore-age-identity: no YubiKey age identity found\n' >&2
  printf 'Plug the YubiKey holding the dotfiles PIV identity, or restore %s from Proton Pass.\n' "$identity" >&2
  exit 1
fi

install -m 600 "$tmp_identity" "$identity"
if [ "$new_recipient_count" -gt 0 ]; then
  install -m 600 "$tmp_recipients" "$recipients"
fi

printf 'restore-age-identity: wrote %d identity line(s) and %d recipient(s)\n' \
  "$new_identity_count" "$new_recipient_count"
printf 'Next: plug the backup YubiKey and run this command again to add its identity, then run: just apply\n'

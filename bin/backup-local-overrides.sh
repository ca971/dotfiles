#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-local-overrides.sh
# @description Create an age-encrypted, checksummed backup of the machine-local
#              dotfiles overrides in `local/` (local.env, local.zsh,
#              SSH fragments).
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         bin/restore-local-overrides.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
local_dir="${LOCAL_OVERRIDES_DIR:-$repo/local}"
age_identity="${AGE_IDENTITY:-$home/.config/age/dotfiles-yubikey.txt}"

# Local primary: accessible to launchd/systemd schedulers (iCloud Drive is
# protected by macOS TCC for background agents). When iCloud Drive exists and
# no explicit LOCAL_BACKUP_DIR is set, mirror the encrypted archive there as an
# offsite copy.
if [[ -n "${LOCAL_BACKUP_DIR:-}" ]]; then
  backup_dir="$LOCAL_BACKUP_DIR"
else
  backup_dir="$home/Backups/dotfiles/local-overrides"
fi
mirror_dir=""
if [[ -z "${LOCAL_BACKUP_DIR:-}" && -d "$home/Library/Mobile Documents/com~apple~CloudDocs" ]]; then
  mirror_dir="$home/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/local-overrides"
fi

fail() {
  printf 'backup-local-overrides: %s\n' "$*" >&2
  exit 1
}

# ═══════════════════════════════════════════════════════════════════════════
# CHECKS
# ═══════════════════════════════════════════════════════════════════════════

[[ -d "$local_dir" ]] || fail "missing local overrides directory: $local_dir"
[[ -n "$(find "$local_dir" -type f -print -quit 2>/dev/null)" ]] ||
  fail "no files to back up in $local_dir"
[[ -f "$age_identity" ]] || fail "missing age identity: $age_identity"
command -v age >/dev/null 2>&1 || fail 'age is required'
command -v age-keygen >/dev/null 2>&1 || fail 'age-keygen is required'

if command -v shasum >/dev/null 2>&1; then
  sha_cmd=(shasum -a 256)
elif command -v sha256sum >/dev/null 2>&1; then
  sha_cmd=(sha256sum)
else
  fail 'shasum or sha256sum is required'
fi

# A classic age identity derives its recipient with age-keygen -y; a YubiKey
# plugin identity (AGE-PLUGIN-YUBIKEY-...) cannot, so its recipients live in
# <identity>.recipients (one age1... per line).
if [[ -f "${age_identity}.recipients" ]]; then
  recipients=()
  while IFS= read -r recipient; do
    [[ -n "$recipient" ]] && recipients+=(-r "$recipient")
  done <"${age_identity}.recipients"
  ((${#recipients[@]} > 0)) || fail "empty recipient file: ${age_identity}.recipients"
else
  recipients=(-r "$(age-keygen -y "$age_identity")")
fi

# ═══════════════════════════════════════════════════════════════════════════
# STAGING: copy local/ and write a SHA-256 manifest
# ═══════════════════════════════════════════════════════════════════════════

stage="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-local-backup.XXXXXX")"
temporary_archive=""
cleanup() {
  rm -rf -- "$stage"
  if [[ -n "$temporary_archive" ]]; then
    rm -f -- "$temporary_archive" "${temporary_archive}.sha256"
  fi
}
trap cleanup EXIT

mkdir -p "$stage/local"
cp -R "$local_dir"/. "$stage/local/"
(
  cd "$stage" || exit 1
  find local -type f -exec "${sha_cmd[@]}" {} + >MANIFEST.sha256
)

# ═══════════════════════════════════════════════════════════════════════════
# ARCHIVE AND VERIFICATION
# ═══════════════════════════════════════════════════════════════════════════

mkdir -p "$backup_dir"
stamp="$(date -u +%Y%m%dT%H%M%SZ)"
archive="$backup_dir/local-overrides-$stamp.tar.gz.age"
temporary_archive="$archive.tmp.$$"

COPYFILE_DISABLE=1 tar -C "$stage" -czf - local MANIFEST.sha256 |
  age "${recipients[@]}" -o "$temporary_archive"

# Only publish after a full decrypt, manifest check and source comparison.
verify_dir="$stage/verify"
mkdir -p "$verify_dir"
if ! age -d -i "$age_identity" "$temporary_archive" | tar -xzf - -C "$verify_dir"; then
  fail 'encrypted backup failed verification'
fi
(
  cd "$verify_dir" || exit 1
  "${sha_cmd[@]}" -c MANIFEST.sha256 >/dev/null
) || fail 'decrypted manifest does not match the archive'
diff -r "$local_dir" "$verify_dir/local" >/dev/null ||
  fail 'decrypted contents differ from the source local directory'

"${sha_cmd[@]}" "$temporary_archive" | awk '{print $1}' >"${temporary_archive}.sha256"

mv -- "$temporary_archive" "$archive"
mv -- "${temporary_archive}.sha256" "$archive.sha256"
chmod 600 "$archive" "$archive.sha256"
temporary_archive=""

if [[ -n "$mirror_dir" ]]; then
  mkdir -p "$mirror_dir"
  cp -p -- "$archive" "$archive.sha256" "$mirror_dir/" ||
    printf 'backup-local-overrides: warning: iCloud mirror copy failed\n' >&2
fi

files="$(find "$stage/local" -type f | wc -l | tr -d ' ')"
printf 'local overrides backup written: %s\n' "$archive"
printf 'files: %s (manifest SHA-256 verified, checksum sidecar: %s.sha256)\n' "$files" "$archive"

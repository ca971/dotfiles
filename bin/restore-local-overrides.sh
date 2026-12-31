#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/restore-local-overrides.sh
# @description Verify and restore the age-encrypted local overrides backup
#              (see bin/backup-local-overrides.sh). Supports a non-destructive
#              --drill that compares the restored files with the live local/.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         bin/backup-local-overrides.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
age_identity="${AGE_IDENTITY:-$home/.config/age/dotfiles-yubikey.txt}"

if [[ -n "${LOCAL_BACKUP_DIR:-}" ]]; then
  backup_dir="$LOCAL_BACKUP_DIR"
elif [[ -d "$home/Library/Mobile Documents/com~apple~CloudDocs" ]]; then
  backup_dir="$home/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/local-overrides"
else
  backup_dir="$home/Backups/dotfiles/local-overrides"
fi

fail() {
  printf 'restore-local-overrides: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: restore-local-overrides.sh [options]

  --archive FILE   archive to restore (default: newest local-overrides-*.tar.gz.age)
  --target DIR     destination directory (default: $DOTFILES_DIR/local)
  --dry-run, -n    verify the archive and list its files; write nothing
  --force, -f      move a non-empty target to <target>.bak.<stamp> first
  --drill          restore into a temporary directory and compare with the live local/
  -h, --help       show this help
USAGE
}

archive=""
target="$repo/local"
dry_run=0
force=0
drill=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --archive)
      [[ $# -ge 2 ]] || fail '--archive needs a path'
      archive="$2"; shift 2
      ;;
    --target)
      [[ $# -ge 2 ]] || fail '--target needs a path'
      target="$2"; shift 2
      ;;
    --dry-run | -n)
      dry_run=1; shift
      ;;
    --force | -f)
      force=1; shift
      ;;
    --drill)
      drill=1; shift
      ;;
    -h | --help)
      usage; exit 0
      ;;
    *) fail "unknown argument: $1 (try --help)" ;;
  esac
done

[[ -f "$age_identity" ]] || fail "missing age identity: $age_identity"
command -v age >/dev/null 2>&1 || fail 'age is required'

if command -v shasum >/dev/null 2>&1; then
  sha_cmd=(shasum -a 256)
elif command -v sha256sum >/dev/null 2>&1; then
  sha_cmd=(sha256sum)
else
  fail 'shasum or sha256sum is required'
fi

if [[ -z "$archive" ]]; then
  archive="$(find "$backup_dir" -maxdepth 1 -type f -name 'local-overrides-*.tar.gz.age' \
    -print 2>/dev/null | LC_ALL=C sort | tail -1)"
  [[ -n "$archive" ]] || fail "no local-overrides backup found in $backup_dir"
fi
[[ -f "$archive" ]] || fail "archive not found: $archive"

# The sidecar checksum covers the ciphertext; the age tag covers authenticity.
if [[ -f "$archive.sha256" ]]; then
  expected="$(<"$archive.sha256")"
  actual="$("${sha_cmd[@]}" "$archive" | awk '{print $1}')"
  [[ "$expected" == "$actual" ]] || fail "checksum mismatch for $archive"
else
  printf 'restore-local-overrides: no checksum sidecar for %s (skipping that check)\n' "$archive" >&2
fi

work="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-local-restore.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT

if ! age -d -i "$age_identity" "$archive" | tar -xzf - -C "$work"; then
  fail 'cannot decrypt archive (wrong age identity?)'
fi
[[ -f "$work/MANIFEST.sha256" ]] || fail 'archive has no MANIFEST.sha256'
(
  cd "$work" || exit 1
  "${sha_cmd[@]}" -c MANIFEST.sha256 >/dev/null
) || fail 'manifest verification failed'
[[ -d "$work/local" ]] || fail 'archive has no local/ directory'

count="$(find "$work/local" -type f | wc -l | tr -d ' ')"

if [[ "$drill" -eq 1 ]]; then
  live="$repo/local"
  if [[ -d "$live" ]]; then
    diff -r "$live" "$work/local" >/dev/null ||
      fail "restored contents differ from live $live"
    printf 'restore drill: OK (%s files match %s)\n' "$count" "$live"
  else
    printf 'restore drill: OK (%s files; no live %s to compare)\n' "$count" "$live"
  fi
  exit 0
fi

if [[ "$dry_run" -eq 1 ]]; then
  printf 'archive: %s\n' "$archive"
  printf 'would restore %s files to %s\n' "$count" "$target"
  (
    cd "$work" || exit 1
    find local -type f -print | LC_ALL=C sort
  )
  exit 0
fi

if [[ -e "$target" ]] && [[ -n "$(find "$target" -mindepth 1 -print -quit 2>/dev/null)" ]]; then
  if [[ "$force" -eq 0 ]]; then
    fail "target $target is not empty; pass --force to move it aside first"
  fi
  aside="${target}.bak.$(date -u +%Y%m%dT%H%M%SZ)"
  mv -- "$target" "$aside"
  printf 'moved existing target to %s\n' "$aside"
fi

mkdir -p "$target"
cp -R "$work/local"/. "$target"/
chmod 700 "$target"
find "$target" -type d -exec chmod 700 {} +
find "$target" -type f -exec chmod 600 {} +
printf 'restored %s files to %s\n' "$count" "$target"

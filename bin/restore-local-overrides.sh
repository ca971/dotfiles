#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/restore-local-overrides.sh
# @description Verify and restore the age-encrypted local overrides backup
#              from pCloud (or LOCAL_BACKUP_DIR for legacy/local archives).
#              Supports a non-destructive --drill that compares the restored
#              files with the live local/.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         bin/backup-local-overrides.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
age_identity="${AGE_IDENTITY:-$home/.config/age/dotfiles-yubikey.txt}"

# shellcheck source=../scripts/backup-common.sh
source "$script_dir/../scripts/backup-common.sh"

local_mode=0
backup_dir=""
if [[ -n "${LOCAL_BACKUP_DIR:-}" ]]; then
  local_mode=1
  backup_dir="$LOCAL_BACKUP_DIR"
fi
remote=""
if ((local_mode == 0)); then
  remote="$(backup_remote_default)"
fi

fail() {
  printf 'restore-local-overrides: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: restore-local-overrides.sh [options]

  --archive FILE   archive to restore (default: newest pCloud run, or LOCAL_BACKUP_DIR)
  --target DIR     destination directory (default: $DOTFILES_DIR/local)
  --dry-run, -n    verify the archive and list its files; write nothing
  --force, -f      move a non-empty target to <target>.bak.<stamp> first
  --drill          restore into a temporary directory and compare with the live local/
  -h, --help       show this help
USAGE
}

archive=""
archive_label=""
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

work="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-local-restore.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT

if [[ -z "$archive" ]]; then
  if ((local_mode)); then
    archive="$(find "$backup_dir" -maxdepth 1 -type f -name 'local-overrides-*.tar.gz.age' \
      -print 2>/dev/null | LC_ALL=C sort | tail -1)"
    [[ -n "$archive" ]] || fail "no local-overrides backup found in $backup_dir"
    archive_label="$archive"
  else
    rclone_bin="$(backup_rclone_bin)" || fail 'rclone is required for pCloud restores'
    machine="$(backup_machine_id)" || fail 'could not determine backup machine id'
    base="$remote/machines/$machine/local"
    names="$("$rclone_bin" lsf --dirs-only "$base/" 2>/dev/null |
      sed 's#/$##' | LC_ALL=C sort -r || true)"
    run=""
    while IFS= read -r name; do
      [[ -n "$name" ]] || continue
      if grep -qx '_SUCCESS' < <("$rclone_bin" lsf --files-only "$base/$name/" 2>/dev/null); then
        run="$base/$name"
        break
      fi
    done <<<"$names"
    [[ -n "$run" ]] || fail "no complete local-overrides backup found under $base"
    archive="$work/local-overrides.tar.gz.age"
    archive_label="$run/local-overrides.tar.gz.age"
    "$rclone_bin" copyto "$run/local-overrides.tar.gz.age" "$archive" ||
      fail "could not download archive from $run"
    "$rclone_bin" copyto "$run/local-overrides.tar.gz.age.sha256" "$archive.sha256" ||
      fail "could not download checksum from $run"
  fi
fi
[[ -f "$archive" ]] || fail "archive not found: $archive"
[[ -n "$archive_label" ]] || archive_label="$archive"

# The sidecar checksum covers the ciphertext; the age tag covers authenticity.
if [[ -f "$archive.sha256" ]]; then
  expected="$(<"$archive.sha256")"
  actual="$("${sha_cmd[@]}" "$archive" | awk '{print $1}')"
  [[ "$expected" == "$actual" ]] || fail "checksum mismatch for $archive_label"
else
  printf 'restore-local-overrides: no checksum sidecar for %s (skipping that check)\n' "$archive_label" >&2
fi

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
  printf 'archive: %s\n' "$archive_label"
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
  aside="${target}.bak.$(backup_local_stamp)"
  mv -- "$target" "$aside"
  printf 'moved existing target to %s\n' "$aside"
fi

mkdir -p "$target"
cp -R "$work/local"/. "$target"/
chmod 700 "$target"
find "$target" -type d -exec chmod 700 {} +
find "$target" -type f -exec chmod 600 {} +
printf 'restored %s files to %s\n' "$count" "$target"

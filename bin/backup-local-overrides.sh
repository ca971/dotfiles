#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/backup-local-overrides.sh
# @description Create an age-encrypted, checksummed backup of the machine-local
#              dotfiles overrides in `local/`, verified locally, then upload it
#              to pCloud under machines/<machine>/local/<local-stamp>/.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         bin/restore-local-overrides.sh, docs/LOCAL-BACKUP.md, docs/BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
repo="${DOTFILES_DIR:-$home/dev/src/github.com/ca971/dotfiles}"
local_dir="${LOCAL_OVERRIDES_DIR:-$repo/local}"
age_identity="${AGE_IDENTITY:-$home/.config/age/dotfiles-yubikey.txt}"

# shellcheck source=../scripts/backup-common.sh
source "$script_dir/../scripts/backup-common.sh"

stage=""
temporary_archive=""
alert_on_failure="${BACKUP_ALERT_ON_FAILURE:-0}"
cleanup() {
  local status=$?
  if [[ -n "$stage" ]]; then
    rm -rf -- "$stage"
  fi
  if [[ -n "$temporary_archive" ]]; then
    rm -f -- "$temporary_archive" "${temporary_archive}.sha256"
  fi
  if ((status != 0)) && [[ "$alert_on_failure" == "1" ]]; then
    "$script_dir/../bin/backup-alert.sh" "local overrides backup failed (exit $status)" || true
  fi
  exit "$status"
}
trap cleanup EXIT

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
  printf 'backup-local-overrides: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage: backup-local-overrides.sh [options]

  --once-per-day          skip when a successful backup was already recorded today
  --skip-decrypt-verify   verify tar contents and ciphertext without decrypting
                          (scheduled use; run restore-local-drill for decrypt verification)
  -h, --help              show this help
USAGE
}

once_per_day=0
verify_decrypt=1
while (($#)); do
  case "$1" in
    --once-per-day)
      once_per_day=1
      shift
      ;;
    --skip-decrypt-verify)
      verify_decrypt=0
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      fail "unknown argument: $1 (try --help)"
      ;;
  esac
done

state_file="${LOCAL_BACKUP_STATE_FILE:-$home/.local/state/dotfiles/local-backup/last-success}"
if ((once_per_day)) && [[ -s "$state_file" ]]; then
  last_success="$(tr -d '[:space:]' <"$state_file")"
  if [[ "${last_success:0:10}" == "$(date +%Y-%m-%d)" ]]; then
    printf 'backup-local-overrides: skipped (already backed up today: %s)\n' "$last_success"
    exit 0
  fi
fi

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

if ((local_mode == 0)); then
  rclone_bin="$(backup_rclone_bin)" || fail 'rclone is required for pCloud backups'
  machine="$(backup_machine_id)" || fail 'could not determine backup machine id'
fi

# Use the same public recipient set as the AI backup: tracked recipients
# (including the offline recovery recipient), the YubiKey recipients and any
# machine-specific extra recipients. This keeps the recovery identity able to
# decrypt a local archive during an automated drill or disaster recovery.
recipients=()
recipient_list=()
add_recipients_file() {
  local file="$1" recipient existing duplicate
  [[ -f "$file" ]] || return 0
  while IFS= read -r recipient; do
    [[ -n "$recipient" && "$recipient" != \#* ]] || continue
    duplicate=0
    for existing in ${recipient_list[@]+"${recipient_list[@]}"}; do
      if [[ "$existing" == "$recipient" ]]; then
        duplicate=1
        break
      fi
    done
    ((duplicate)) && continue
    recipient_list+=("$recipient")
    recipients+=(-r "$recipient")
  done <"$file"
}
add_recipients_file "$repo/definitions/backup-recipients.txt"
add_recipients_file "${age_identity}.recipients"
add_recipients_file "$home/.config/age/dotfiles-backup-recipients.txt"
if ((${#recipients[@]} == 0)); then
  recipients=(-r "$(age-keygen -y "$age_identity")")
fi

# ═══════════════════════════════════════════════════════════════════════════
# STAGING: copy local/ and write a SHA-256 manifest
# ═══════════════════════════════════════════════════════════════════════════

stage="$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-local-backup.XXXXXX")"

mkdir -p "$stage/local"
cp -R "$local_dir"/. "$stage/local/"
(
  cd "$stage" || exit 1
  find local -type f -exec "${sha_cmd[@]}" {} + >MANIFEST.sha256
)

# ═══════════════════════════════════════════════════════════════════════════
# ARCHIVE AND VERIFICATION
# ═══════════════════════════════════════════════════════════════════════════

stamp="$(backup_local_stamp)"
tar_path="$stage/local-overrides.tar.gz"
archive="$stage/local-overrides.tar.gz.age"
sidecar="${archive}.sha256"

COPYFILE_DISABLE=1 tar -C "$stage" -czf "$tar_path" local MANIFEST.sha256

# Verify the tar payload before encryption.
verify_dir="$stage/verify-tar"
mkdir -p "$verify_dir"
if ! tar -xzf "$tar_path" -C "$verify_dir"; then
  fail 'created archive could not be extracted'
fi
(
  cd "$verify_dir" || exit 1
  "${sha_cmd[@]}" -c MANIFEST.sha256 >/dev/null
) || fail 'archive manifest does not match the staged local directory'
diff -r "$local_dir" "$verify_dir/local" >/dev/null ||
  fail 'archive contents differ from the source local directory'
rm -rf -- "$verify_dir"

age "${recipients[@]}" -o "$archive" "$tar_path"
rm -f -- "$tar_path"

if ((verify_decrypt)); then
  # Manual runs also prove that the YubiKey identity can decrypt the result.
  verify_dir="$stage/verify"
  mkdir -p "$verify_dir"
  if ! age -d -i "$age_identity" "$archive" | tar -xzf - -C "$verify_dir"; then
    fail 'encrypted backup failed verification'
  fi
  (
    cd "$verify_dir" || exit 1
    "${sha_cmd[@]}" -c MANIFEST.sha256 >/dev/null
  ) || fail 'decrypted manifest does not match the archive'
  diff -r "$local_dir" "$verify_dir/local" >/dev/null ||
    fail 'decrypted contents differ from the source local directory'
  rm -rf -- "$verify_dir"
fi

"${sha_cmd[@]}" "$archive" | awk '{print $1}' >"$sidecar"

files="$(find "$stage/local" -type f | wc -l | tr -d ' ')"

if ((local_mode)); then
  mkdir -p "$backup_dir"
  final_archive="$backup_dir/local-overrides-$stamp.tar.gz.age"
  temporary_archive="$final_archive.tmp.$$"
  cp -- "$archive" "$temporary_archive"
  cp -- "$sidecar" "${temporary_archive}.sha256"
  mv -- "$temporary_archive" "$final_archive"
  mv -- "${temporary_archive}.sha256" "${final_archive}.sha256"
  chmod 600 "$final_archive" "${final_archive}.sha256"
  temporary_archive=""
  sidecar_label="${final_archive}.sha256"
  printf 'local overrides backup written: %s\n' "$final_archive"
else
  upload="$stage/upload"
  mkdir -p "$upload"
  cp -- "$archive" "$upload/local-overrides.tar.gz.age"
  cp -- "$sidecar" "$upload/local-overrides.tar.gz.age.sha256"
  remote_dir="$remote/machines/$machine/local/$stamp"
  "$rclone_bin" copy "$upload" "$remote_dir"
  "$rclone_bin" check "$upload" "$remote_dir" --one-way --size-only
  success="$stage/_SUCCESS"
  printf '%s\n' "$stamp" >"$success"
  "$rclone_bin" copyto "$success" "$remote_dir/_SUCCESS"
  "$rclone_bin" lsf --files-only "$remote_dir/" >"$stage/remote-files.txt"
  grep -qx '_SUCCESS' "$stage/remote-files.txt" ||
    fail "remote backup verification failed: missing _SUCCESS in $remote_dir"
  secondary="${LOCAL_BACKUP_SECONDARY_REMOTE:-${BACKUP_SECONDARY_REMOTE:-}}"
  if [[ -n "$secondary" ]]; then
    secondary_dir="$secondary/machines/$machine/local/$stamp"
    "$rclone_bin" copy "$upload" "$secondary_dir"
    "$rclone_bin" check "$upload" "$secondary_dir" --one-way --size-only
    "$rclone_bin" copyto "$success" "$secondary_dir/_SUCCESS"
    "$rclone_bin" lsf --files-only "$secondary_dir/" >"$stage/secondary-files.txt"
    grep -qx '_SUCCESS' "$stage/secondary-files.txt" ||
      fail "secondary backup verification failed: missing _SUCCESS in $secondary_dir"
    printf 'secondary copy written: %s/local-overrides.tar.gz.age\n' "$secondary_dir"
  fi
  sidecar_label="$remote_dir/local-overrides.tar.gz.age.sha256"
  printf 'local overrides backup written: %s/local-overrides.tar.gz.age\n' "$remote_dir"
fi
mkdir -p "$(dirname "$state_file")"
printf '%s\n' "$stamp" >"$state_file.tmp.$$"
mv -- "$state_file.tmp.$$" "$state_file"
chmod 600 "$state_file"
if ((verify_decrypt)); then
  printf 'files: %s (manifest SHA-256 verified, checksum sidecar: %s)\n' "$files" "$sidecar_label"
else
  printf 'files: %s (archive contents and ciphertext verified; decrypt verification deferred to restore drill, checksum sidecar: %s)\n' \
    "$files" "$sidecar_label"
fi

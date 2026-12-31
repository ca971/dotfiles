#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/prune-local-backups.sh
# @description Prune old encrypted local-override backups, keeping the newest
#              N archives and their SHA-256 sidecars. Dry-run by default.
#              --min-age-days protects recent archives even when the count is
#              exceeded (safe for scheduled pruning).
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         bin/backup-local-overrides.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
backup_dir="${LOCAL_BACKUP_DIR:-$home/Backups/dotfiles/local-overrides}"

usage() {
  cat <<'USAGE'
Usage: prune-local-backups.sh [--keep N] [--min-age-days N] [--backup-dir DIR] [--dry-run] [--yes]

Keep the N newest local-overrides-*.tar.gz.age archives (default: 10) and
remove older archives with their .sha256 sidecars, but never remove an
archive younger than --min-age-days (default: 0). Dry-run unless --yes is
given. Only files matching the backup naming pattern are ever removed.
USAGE
}

keep=10
min_age_days=0
apply=0
while (($#)); do
  case "$1" in
    --keep)
      (($# >= 2)) || {
        printf 'prune-local-backups: --keep requires a value\n' >&2
        exit 2
      }
      keep="$2"
      shift 2
      ;;
    --keep=*)
      keep="${1#--keep=}"
      shift
      ;;
    --min-age-days)
      (($# >= 2)) || {
        printf 'prune-local-backups: --min-age-days requires a value\n' >&2
        exit 2
      }
      min_age_days="$2"
      shift 2
      ;;
    --min-age-days=*)
      min_age_days="${1#--min-age-days=}"
      shift
      ;;
    --backup-dir)
      (($# >= 2)) || {
        printf 'prune-local-backups: --backup-dir requires a value\n' >&2
        exit 2
      }
      backup_dir="$2"
      shift 2
      ;;
    --backup-dir=*)
      backup_dir="${1#--backup-dir=}"
      shift
      ;;
    --dry-run)
      apply=0
      shift
      ;;
    --yes)
      apply=1
      shift
      ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      printf 'prune-local-backups: unknown argument: %s\n' "$1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if ! [[ "$keep" =~ ^[1-9][0-9]*$ ]]; then
  printf 'prune-local-backups: --keep must be a positive integer\n' >&2
  exit 2
fi
if ! [[ "$min_age_days" =~ ^[0-9]+$ ]]; then
  printf 'prune-local-backups: --min-age-days must be a non-negative integer\n' >&2
  exit 2
fi

if [[ ! -d "$backup_dir" ]]; then
  printf 'prune-local-backups: no backup directory: %s\n' "$backup_dir"
  exit 0
fi

shopt -s nullglob
archives=("$backup_dir"/local-overrides-*.tar.gz.age)
if ((${#archives[@]} == 0)); then
  printf 'prune-local-backups: no local-overrides archives in %s\n' "$backup_dir"
  exit 0
fi

sorted=()
while IFS= read -r archive; do
  sorted+=("$archive")
done < <(printf '%s\n' "${archives[@]}" | sort -r)

now="$(date +%s)"
min_age_seconds=$((min_age_days * 86400))
removed=0
skipped_recent=0
for ((index = keep; index < ${#sorted[@]}; index++)); do
  archive="${sorted[index]}"
  sidecar="${archive}.sha256"
  mtime="$(stat -c %Y -- "$archive" 2>/dev/null || /usr/bin/stat -f %m -- "$archive" 2>/dev/null || printf '%s' "$now")"
  if ((min_age_seconds > 0 && now - mtime < min_age_seconds)); then
    skipped_recent=$((skipped_recent + 1))
    continue
  fi
  if ((apply)); then
    rm -f -- "$archive" "$sidecar"
    printf 'removed: %s\n' "$archive"
  else
    printf 'would remove: %s\n' "$archive"
  fi
  removed=$((removed + 1))
done

if ((apply)); then
  printf 'prune-local-backups: kept %d newest archive(s), removed %d, kept %d recent\n' \
    "$((${#sorted[@]} - removed - skipped_recent))" "$removed" "$skipped_recent"
else
  printf 'prune-local-backups: dry-run: keep %d newest, would remove %d, kept %d recent (use --yes to delete)\n' \
    "$keep" "$removed" "$skipped_recent"
fi

#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/prune-local-backups.sh
# @description Prune old encrypted local-override backups, keeping the newest
#              N archives and their SHA-256 sidecars. Dry-run by default.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         bin/backup-local-overrides.sh, docs/LOCAL-BACKUP.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail
umask 077

home="${HOME:?}"
if [[ -n "${LOCAL_BACKUP_DIR:-}" ]]; then
  backup_dir="$LOCAL_BACKUP_DIR"
elif [[ -d "$home/Library/Mobile Documents/com~apple~CloudDocs" ]]; then
  backup_dir="$home/Library/Mobile Documents/com~apple~CloudDocs/Backups/dotfiles/local-overrides"
else
  backup_dir="$home/Backups/dotfiles/local-overrides"
fi

usage() {
  cat <<'USAGE'
Usage: prune-local-backups.sh [--keep N] [--dry-run] [--yes]

Keep the N newest local-overrides-*.tar.gz.age archives (default: 10) and
remove older archives with their .sha256 sidecars. Dry-run unless --yes is
given. Only files matching the backup naming pattern are ever removed.
USAGE
}

keep=10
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

removed=0
for ((index = keep; index < ${#sorted[@]}; index++)); do
  archive="${sorted[index]}"
  sidecar="${archive}.sha256"
  if ((apply)); then
    rm -f -- "$archive" "$sidecar"
    printf 'removed: %s\n' "$archive"
  else
    printf 'would remove: %s\n' "$archive"
  fi
  removed=$((removed + 1))
done

if ((apply)); then
  printf 'prune-local-backups: kept %d newest archive(s), removed %d\n' \
    "$((${#sorted[@]} - removed))" "$removed"
else
  printf 'prune-local-backups: dry-run: keep %d newest, would remove %d (use --yes to delete)\n' \
    "$keep" "$removed"
fi

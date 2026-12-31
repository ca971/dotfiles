#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/import-mas-apps.sh
# @description Discover Mac App Store apps installed with `mas` and add any
#              missing ones to manifests/sources/Brewfile.mas (workstation
#              profile). Dry-run by default; use --yes to write.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         manifests/sources/Brewfile.mas, docs/UPDATE-REVIEW.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
source_file="$repo_dir/manifests/sources/Brewfile.mas"
apply=0

for arg in "$@"; do
  case "$arg" in
    --yes) apply=1 ;;
    --dry-run) apply=0 ;;
    -h | --help)
      printf 'Usage: %s [--dry-run|--yes]\n' "${0##*/}"
      printf 'Adds installed Mac App Store apps missing from manifests/sources/Brewfile.mas.\n'
      exit 0
      ;;
    *)
      printf 'import-mas-apps: unknown argument: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

command -v mas >/dev/null 2>&1 || {
  printf 'import-mas-apps: mas is not installed\n' >&2
  exit 1
}

added=0
while IFS=$'\t' read -r id name; do
  [ -n "$id" ] || continue
  [ -n "$name" ] || continue
  if grep -Eq "^mas .*id: ${id}([[:space:]]|$)" "$source_file"; then
    continue
  fi
  line="mas \"${name}\", id: ${id} # @profiles: workstation"
  if ((apply)); then
    printf '%s\n' "$line" >>"$source_file"
  fi
  printf 'missing: %s\n' "$line"
  added=$((added + 1))
done < <(mas list 2>/dev/null | sed -E 's/^[[:space:]]*([0-9]+)[[:space:]]+(.*)[[:space:]]+\(([^()]*)\)[[:space:]]*$/\1\t\2/' | awk -F'\t' 'NF == 2 { name=$2; sub(/[[:space:]]+$/, "", name); print $1 "\t" name }')

if ((apply)) && ((added > 0)); then
  printf 'import-mas-apps: added %d app(s); run just generate\n' "$added"
elif ((apply)); then
  printf 'import-mas-apps: manifest already complete\n'
else
  printf 'import-mas-apps: dry-run: %d app(s) missing (use --yes to add)\n' "$added"
fi

#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/stale-clean.sh
# @description Remove legacy dotfiles clones and stale state directories.
#              Dry-run by default; pass --yes to delete after reviewing
#              scripts/stale-state-report.sh.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         scripts/stale-state-report.sh, docs/HYGIENE.md
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

home="${HOME:?}"
yes=0

for arg in "$@"; do
  case "$arg" in
    --yes | -y) yes=1 ;;
    -h | --help)
      printf 'Usage: stale-clean.sh [--yes]\n\n'
      printf 'Without --yes: list what would be removed. With --yes: remove it.\n'
      exit 0
      ;;
    *)
      printf 'stale-clean: unknown argument: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

# Never include ~/.dotfiles-v2-archive: the AI backup still reads it.
candidates=(
  ".dotfiles.bak"
  ".dotfiles.old"
  "dotfiles.bak"
  "dotfiles.dev"
  "dotfiles.old"
  ".config/MBP"
  ".config/dev-nvim"
  ".config/nvim.bak"
  ".config/wezterm.bak"
  ".config/ghostty.bak"
)

present=()
for rel in "${candidates[@]}"; do
  if [ -e "$home/$rel" ] || [ -L "$home/$rel" ]; then
    present+=("$rel")
  fi
done

if [ "${#present[@]}" -eq 0 ]; then
  printf 'stale-clean: nothing to remove\n'
  exit 0
fi

if [ "$yes" != 1 ]; then
  printf 'Would remove:\n'
  for rel in "${present[@]}"; do
    printf '  %s\n' "$home/$rel"
  done
  printf 'Run with --yes to remove these paths.\n'
  exit 0
fi

for rel in "${present[@]}"; do
  rm -rf -- "${home:?}/$rel" && printf 'removed %s\n' "$home/$rel"
done

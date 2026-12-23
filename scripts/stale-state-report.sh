#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/stale-state-report.sh
# @description Read-only inventory of legacy dotfiles clones and stale state
#              directories left by the v1/v2 to v3 migration (audit M5).
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         scripts/stale-clean.sh, docs/HYGIENE.md
# ═══════════════════════════════════════════════════════════════════════════

set -uo pipefail

home="${HOME:?}"

# Paths that are superseded by ~/dotfiles. ~/.dotfiles-v2-archive is NOT here:
# the AI backup still reads it.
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

printf 'Legacy dotfiles state under %s\n\n' "$home"
found=0
for rel in "${candidates[@]}"; do
  path="$home/$rel"
  if [ -e "$path" ] || [ -L "$path" ]; then
    size=$(du -sh "$path" 2>/dev/null | cut -f1)
    printf '  %-24s %s\n' "$rel" "$size"
    found=$((found + 1))
  fi
done

if [ "$found" -eq 0 ]; then
  printf '  none\n'
else
  printf '\n  %s legacy path(s). Remove with: just stale-clean --yes\n' "$found"
fi

printf '\nKept on purpose: ~/.dotfiles-v2-archive (referenced by docs/AI-BACKUP.md).\n'

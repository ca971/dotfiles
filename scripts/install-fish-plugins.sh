#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-fish-plugins.sh
# @description Install fisher (the fish plugin manager) and the plugins listed
#              in shells/fish/fisher-plugins.txt.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         shells/fish/fisher-plugins.txt, shells/fish/config.fish
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest="$repo_dir/shells/fish/fisher-plugins.txt"

if ! command -v fish >/dev/null 2>&1; then
  printf '%s\n' 'install-fish-plugins: fish is not installed; skipping'
  exit 0
fi

if [[ ! -f "$manifest" ]]; then
  printf 'install-fish-plugins: manifest not found: %s\n' "$manifest" >&2
  exit 1
fi

plugins=()
while IFS= read -r line || [[ -n "$line" ]]; do
  line="${line%%#*}"
  line="$(printf '%s' "$line" | tr -d '[:space:]')"
  [[ -n "$line" ]] && plugins+=("$line")
done <"$manifest"

if ! fish -c 'functions -q fisher' >/dev/null 2>&1; then
  printf '%s\n' 'install-fish-plugins: installing fisher'
  fish -c 'curl -fsSL --retry 3 --retry-delay 2 --retry-all-errors https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher install jorgebucaran/fisher' || {
    printf '%s\n' 'install-fish-plugins: fisher bootstrap failed' >&2
    exit 1
  }
fi

if [[ ${#plugins[@]} -gt 0 ]]; then
  fish -c 'fisher install $argv' "${plugins[@]}"
fi

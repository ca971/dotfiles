#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/profile-shell.sh
# @description Per-function zsh startup profile (zprof) for the interactive
#              shell: where the startup budget goes.
# @author      ca971
# @license     MIT
# @since       2026-12-24
# @see         scripts/measure-shell-startup.py, docs/SHELLS.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

limit="${1:-25}"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-zprof.XXXXXX")
trap 'rm -rf "$tmp"' EXIT

# Load zprof before the real .zshenv so the whole startup is profiled. The
# real .zshenv sets ZDOTDIR back to the normal directory, so the normal
# .zshrc runs unchanged.
printf '%s\n' 'zmodload zsh/zprof' 'source "$HOME/.zshenv"' >"$tmp/.zshenv"

if command -v timeout >/dev/null 2>&1; then
  ZDOTDIR="$tmp" timeout 60 zsh -i -c 'zprof' 2>/dev/null | sed -n "1,${limit}p"
else
  ZDOTDIR="$tmp" zsh -i -c 'zprof' 2>/dev/null | sed -n "1,${limit}p"
fi

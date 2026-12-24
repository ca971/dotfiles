#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/wsl-ci-check.sh
# @description Validate the WSL platform path inside a real WSL distribution:
#              the kernel signature and the zsh platform detection.
# @author      ca971
# @license     MIT
# @since       2026-12-24
# @see         .github/workflows/wsl.yml, home/dot_config/zsh/core/00-platform.zsh
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

if [ -n "${BASH_SOURCE[0]:-}" ]; then
  repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
else
  repo_dir=$PWD
fi

if ! grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null; then
  printf '%s\n' 'wsl-ci-check: /proc/version does not look like WSL' >&2
  exit 1
fi

detected=$(zsh -fc "source '$repo_dir/home/dot_config/zsh/core/00-platform.zsh' >/dev/null 2>&1; _detect_platform; print -r -- \"\$ZSH_PLATFORM\"")
if [ "$detected" != "wsl" ]; then
  printf 'wsl-ci-check: zsh platform detection returned %s, expected wsl\n' "$detected" >&2
  exit 1
fi

# The WSL platform module must parse and guard on the detected platform.
zsh -n "$repo_dir/home/dot_config/zsh/platform/wsl.zsh"
if ! zsh -fc "
  ZSH_PLATFORM=wsl
  has() { command -v -- \"\$1\" >/dev/null 2>&1; }
  log_debug() { :; }
  source '$repo_dir/home/dot_config/zsh/platform/wsl.zsh'
" >/dev/null 2>&1; then
  printf '%s\n' 'wsl-ci-check: wsl platform module failed to load' >&2
  exit 1
fi

printf '%s\n' 'wsl-ci-check: OK (WSL platform detected)'

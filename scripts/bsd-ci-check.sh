#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/bsd-ci-check.sh
# @description BSD validation used by the BSD workflow: shell syntax, platform
#              detection and the BSD Bats tests.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         .github/workflows/bsd.yml, tests/bsd.bats
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$repo_dir"

sh -n bootstrap.sh
bash -n install.sh
bash -n scripts/install-prerequisites.sh
bash -n scripts/install-system-packages.sh
zsh -n home/dot_config/zsh/core/00-platform.zsh
for file in home/dot_config/zsh/platform/freebsd.zsh \
  home/dot_config/zsh/platform/openbsd.zsh \
  home/dot_config/zsh/platform/netbsd.zsh; do
  zsh -n "$file"
done

ostype=$(uname -s | tr '[:upper:]' '[:lower:]')
detected=$(zsh -fc "OSTYPE='$ostype'; source '$repo_dir/home/dot_config/zsh/core/00-platform.zsh' >/dev/null 2>&1; _detect_platform; print -r -- \"\$ZSH_PLATFORM\"")
printf 'detected platform: %s (from %s)\n' "$detected" "$ostype"
case "$detected" in
  freebsd | openbsd | netbsd) ;;
  *)
    printf 'bsd-ci-check: unexpected platform: %s\n' "$detected" >&2
    exit 1
    ;;
esac

if command -v bats >/dev/null 2>&1; then
  bats tests/bsd.bats
else
  printf 'bsd-ci-check: bats not installed; skipping the BSD Bats tests\n'
fi

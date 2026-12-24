#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/platform-module-check.sh
# @description Verify that the zsh platform module for the current kernel
#              exists and parses (darwin, linux, wsl, freebsd, openbsd, netbsd).
# @author      ca971
# @license     MIT
# @since       2026-12-24
# @see         docs/PLATFORMS.md, home/dot_config/zsh/platform/
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

case "$(uname -s)" in
  Darwin) platform=darwin ;;
  Linux)
    if grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null; then
      platform=wsl
    else
      platform=linux
    fi
    ;;
  FreeBSD) platform=freebsd ;;
  OpenBSD) platform=openbsd ;;
  NetBSD) platform=netbsd ;;
  *)
    printf 'platform module: unknown kernel %s\n' "$(uname -s)" >&2
    exit 1
    ;;
esac

module="$repo_dir/home/dot_config/zsh/platform/$platform.zsh"
if [ ! -f "$module" ]; then
  printf 'platform module: missing %s\n' "$module" >&2
  exit 1
fi
zsh -n "$module" || exit 1
printf 'platform module: %s OK\n' "$platform"

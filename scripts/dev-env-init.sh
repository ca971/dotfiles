#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/dev-env-init.sh
# @description Non-destructive scaffold for the reproducible ~/dev workspace:
#              canonical clones (ghq root), worktrees (gwq basedir), scratch
#              and tools. It never moves or deletes existing directories.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         docs/DEV-ENVIRONMENT.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

root="$HOME/dev"
dry_run=0
for arg in "$@"; do
  case "$arg" in
    --root=*) root="${arg#--root=}" ;;
    --dry-run) dry_run=1 ;;
    -h | --help)
      printf 'Usage: %s [--root PATH] [--dry-run]\n' "${0##*/}"
      printf 'Creates src/, worktrees/, scratch/ and tools/ under the workspace root.\n'
      exit 0
      ;;
    *)
      printf 'dev-env-init: unknown argument: %s\n' "$arg" >&2
      exit 2
      ;;
  esac
done

case "$root" in
  /*) ;;
  *) root="$PWD/$root" ;;
esac

if ((dry_run)); then
  printf 'would create:\n'
  printf '  %s/src\n  %s/worktrees\n  %s/scratch\n  %s/tools\n' "$root" "$root" "$root" "$root"
  printf 'ghq:  git config --global ghq.root %s/src\n' "$root"
  printf 'gwq:  basedir = "%s/worktrees" in ~/.config/gwq/config.toml\n' "$root"
  exit 0
fi

mkdir -p "$root/src" "$root/worktrees" "$root/scratch" "$root/tools"
printf 'dev workspace ready: %s\n' "$root"
printf '  src/        canonical clones (ghq root)\n'
printf '  worktrees/  parallel branches (gwq basedir)\n'
printf '  scratch/    disposable experiments\n'
printf '  tools/      workspace-local scripts\n'
printf 'Next:\n'
printf '  git config --global ghq.root "%s/src"\n' "$root"
printf '  set gwq basedir to "%s/worktrees" in ~/.config/gwq/config.toml\n' "$root"
printf '  ghq get <owner>/<repo>  (or clone into src/<host>/<owner>/<repo>)\n'

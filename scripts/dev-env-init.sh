#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/dev-env-init.sh
# @description Non-destructive scaffold for the reproducible ~/dev workspace:
#              canonical clones (ghq root), worktrees (gwq basedir), tmp, docs,
#              archives and tools. It never moves or deletes existing directories.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         docs/DEV-ENVIRONMENT.md
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

root="$HOME/dev"
dry_run=0
while (($#)); do
  case "$1" in
    --root)
      (($# >= 2)) || {
        printf 'dev-env-init: --root requires a path\n' >&2
        exit 2
      }
      root="$2"
      shift 2
      ;;
    --root=*)
      root="${1#--root=}"
      shift
      ;;
    --dry-run)
      dry_run=1
      shift
      ;;
    -h | --help)
      printf 'Usage: %s [--root PATH] [--dry-run]\n' "${0##*/}"
      printf 'Creates src/, worktrees/, tmp/, docs/, archives/ and tools/ under the workspace root.\n'
      exit 0
      ;;
    *)
      printf 'dev-env-init: unknown argument: %s\n' "$1" >&2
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
  printf '  %s/src\n  %s/worktrees\n  %s/tmp\n  %s/docs\n  %s/archives\n  %s/tools\n' \
    "$root" "$root" "$root" "$root" "$root" "$root"
  printf 'ghq:  git config --global ghq.root %s/src\n' "$root"
  printf 'gwq:  basedir = "%s/worktrees" in ~/.config/gwq/config.toml\n' "$root"
  exit 0
fi

mkdir -p "$root/src" "$root/worktrees" "$root/tmp" "$root/docs" "$root/archives" "$root/tools"
printf 'dev workspace ready: %s\n' "$root"
printf '  src/        canonical clones (ghq root)\n'
printf '  worktrees/  parallel branches (gwq basedir)\n'
printf '  tmp/        disposable experiments\n'
printf '  docs/       workspace documentation and notes\n'
printf '  archives/   long-lived local archives\n'
printf '  tools/      workspace-local scripts\n'
printf 'Next:\n'
printf '  git config --global ghq.root "%s/src"\n' "$root"
printf '  set gwq basedir to "%s/worktrees" in ~/.config/gwq/config.toml\n' "$root"
printf '  ghq get <owner>/<repo>  (or clone into src/<host>/<owner>/<repo>)\n'

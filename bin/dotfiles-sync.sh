#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        bin/dotfiles-sync.sh
# @description Safely fetch and fast-forward/rebase the dotfiles repository.
#              Skips cleanly when the current branch has no upstream (for
#              example a merged feature branch left checked out) so Topgrade
#              and `dot update` do not fail on a deleted remote branch.
# @author      ca971
# @license     MIT
# @since       2026-12-31
# @see         home/dot_config/topgrade.toml, functions/update.zsh
# ═══════════════════════════════════════════════════════════════════════════

set -euo pipefail

repo="${DOTFILES_DIR:-$HOME/dev/src/github.com/ca971/dotfiles}"
cd "$repo"

if git remote get-url origin >/dev/null 2>&1; then
  if ! git fetch --prune; then
    printf 'dotfiles-sync: fetch failed (network or key unavailable); skipping pull\n' >&2
    exit 0
  fi
fi

branch="$(git symbolic-ref --short -q HEAD || true)"
if [ -z "$branch" ]; then
  printf 'dotfiles-sync: detached HEAD; skipping pull\n'
  exit 0
fi

upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null || true)"
if [ -n "$upstream" ]; then
  git pull --rebase --autostash
  exit 0
fi

# A local main without an upstream is recoverable automatically.
if [ "$branch" = "main" ] && git show-ref --verify --quiet refs/remotes/origin/main; then
  git branch --set-upstream-to=origin/main main
  git pull --rebase --autostash
  exit 0
fi

printf 'dotfiles-sync: branch %s has no upstream; skipping pull\n' "$branch"
printf 'dotfiles-sync: switch to main (git switch main) or set an upstream to resume updates\n'
exit 0

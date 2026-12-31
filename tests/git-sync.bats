#!/usr/bin/env bats
# @file        tests/git-sync.bats
# @description Bats checks for the safe dotfiles sync helper used by Topgrade.
# @author      ca971
# @license     MIT
# @since       2026-12-31

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-sync.XXXXXX")
}

teardown() {
  rm -rf "$tmp"
}

@test "dotfiles-sync skips a branch with no upstream instead of failing" {
  git init -q -b main "$tmp/repo"
  git -C "$tmp/repo" config user.email test@example.com
  git -C "$tmp/repo" config user.name Test
  printf 'x\n' >"$tmp/repo/file"
  git -C "$tmp/repo" add file
  git -C "$tmp/repo" -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm "test: init"
  git -C "$tmp/repo" switch -c merged-branch

  run env DOTFILES_DIR="$tmp/repo" "$repo/bin/dotfiles-sync.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"has no upstream; skipping pull"* ]]
}

@test "dotfiles-sync sets upstream on main when origin/main exists" {
  git init -q --bare -b main "$tmp/origin.git"
  git clone -q "$tmp/origin.git" "$tmp/repo"
  git -C "$tmp/repo" config user.email test@example.com
  git -C "$tmp/repo" config user.name Test
  printf 'x\n' >"$tmp/repo/file"
  git -C "$tmp/repo" add file
  git -C "$tmp/repo" -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm "test: init"
  git -C "$tmp/repo" push -q --no-verify origin main

  run env DOTFILES_DIR="$tmp/repo" "$repo/bin/dotfiles-sync.sh"
  [ "$status" -eq 0 ]
  [ "$(git -C "$tmp/repo" rev-parse --abbrev-ref --symbolic-full-name '@{u}')" = "origin/main" ]
}

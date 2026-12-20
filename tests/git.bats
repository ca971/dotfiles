#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/git.bats
# @description Bats tests for Git configuration, signing, and managed hooks.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "git config is rendered with XDG-managed paths" {
  run git config --file "$HOME/.gitconfig" --get init.defaultBranch
  [ "$status" -eq 0 ]
  [ "$output" = "main" ]

  run git config --file "$HOME/.gitconfig" --get core.hooksPath
  [ "$status" -eq 0 ]
  [ "$output" = "~/.config/git/hooks" ]

  run git config --file "$HOME/.gitconfig" --get init.templateDir
  [ "$status" -ne 0 ]
}

@test "git template assets and hooks are deployed" {
  [ -f "$HOME/.config/git/ignore" ]
  [ -f "$HOME/.config/git/attributes" ]
  [ -f "$HOME/.config/git/commit-template" ]
  [ -x "$HOME/.config/git/hooks/pre-commit" ]
  [ -x "$HOME/.config/git/hooks/commit-msg" ]
}

@test "the central hook directory is the single deployed copy" {
  for hook in commit-msg post-merge pre-commit pre-push; do
    [ -x "$HOME/.config/git/hooks/$hook" ]
    cmp -s "$repo/home/dot_config/git/hooks/executable_$hook" "$HOME/.config/git/hooks/$hook"
  done
  cmp -s "$repo/home/dot_config/git/hooks/_lib.sh" "$HOME/.config/git/hooks/_lib.sh"
  [ ! -e "$HOME/.git-templates" ]
  [ ! -e "$HOME/.config/git/hooks/pre-commit.sample" ]
}

@test "a fresh git init uses the central hooks without copying them" {
  fresh="$tmp/fresh-repo"
  git init -q "$fresh"
  git -C "$fresh" config user.name "Hook Test"
  git -C "$fresh" config user.email "hook-test@example.invalid"
  git -C "$fresh" config commit.gpgsign false

  run bash -c 'cd "$1" && git rev-parse --git-path hooks' _ "$fresh"
  [ "$status" -eq 0 ]
  [ "$output" = "$HOME/.config/git/hooks" ]
  [ ! -e "$fresh/.git/hooks/pre-commit" ]
  [ ! -e "$fresh/.git/hooks/commit-msg" ]

  printf 'hello\n' > "$fresh/file.txt"
  git -C "$fresh" add file.txt
  run git -C "$fresh" commit -m "bad message"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Invalid commit message format"* ]]
}

@test "git hooks reports the active directory and detects overrides or leftovers" {
  cd "$repo"
  run "$HOME/.local/bin/git-hooks" --check
  [ "$status" -eq 0 ]
  [[ "$output" == *"Git hooks OK: 4 managed hooks in $HOME/.config/git/hooks"* ]]

  run "$HOME/.local/bin/git-hooks"
  [ "$status" -eq 0 ]
  [[ "$output" == *"core.hooksPath: ~/.config/git/hooks"* ]]
  [[ "$output" == *"local override: none"* ]]
  [[ "$output" == *"init.templateDir: unset"* ]]
  [[ "$output" == *"inactive copies in $repo/.git/hooks: 0"* ]]

  fresh="$tmp/overridden-repo"
  git init -q "$fresh"
  git -C "$fresh" config core.hooksPath .git/hooks
  run bash -c 'cd "$1" && "$2" --check' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -ne 0 ]
  [[ "$output" == *"local core.hooksPath override is set: .git/hooks"* ]]
  [[ "$output" == *"/overridden-repo/.git/hooks (expected"* ]]

  git -C "$fresh" config --unset core.hooksPath
  printf '#!/bin/sh\nexit 0\n' > "$fresh/.git/hooks/pre-commit"
  chmod +x "$fresh/.git/hooks/pre-commit"
  run bash -c 'cd "$1" && "$2" --check' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -ne 0 ]
  [[ "$output" == *"inactive hook copies found in"* ]]
  [[ "$output" == *"/overridden-repo/.git/hooks"* ]]
}

@test "git hooks --all checks every HEAD file through a temporary worktree" {
  fresh="$tmp/all-files-repo"
  git init -q "$fresh"
  git -C "$fresh" config user.name "Hook Test"
  git -C "$fresh" config user.email "hook-test@example.invalid"
  git -C "$fresh" config commit.gpgsign false
  printf '{"ok": true}\n' > "$fresh/data.json"
  printf '[pre-commit]\nenable = json-syntax\n' > "$fresh/.githooks.conf"
  git -C "$fresh" add data.json
  git -C "$fresh" commit -q --no-verify -m "test: valid json"

  run bash -c 'cd "$1" && "$2" --all' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Git hooks --all: pre-commit checks on HEAD"* ]]
  [[ "$output" == *"JSON syntax"* ]]
  [ "$(git -C "$fresh" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]

  printf '{bad json\n' > "$fresh/data.json"
  git -C "$fresh" add data.json
  git -C "$fresh" commit -q --no-verify -m "test: invalid json"
  run bash -c 'cd "$1" && "$2" --all' _ "$fresh" "$HOME/.local/bin/git-hooks"
  [ "$status" -ne 0 ]
  [[ "$output" == *"JSON syntax errors"* ]]
  [ "$(git -C "$fresh" worktree list --porcelain | grep -c '^worktree ')" -eq 1 ]
}

@test "git cheatsheet helper is deployed and reachable through the alias" {
  [ -x "$HOME/.local/bin/git-cheatsheet" ]
  run env PATH="$HOME/.local/bin:$PATH" git cheatsheet -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: git cheatsheet"* ]]
}

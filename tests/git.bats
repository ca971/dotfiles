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
}

@test "git template assets and hooks are deployed" {
  [ -f "$HOME/.config/git/ignore" ]
  [ -f "$HOME/.config/git/attributes" ]
  [ -f "$HOME/.config/git/commit-template" ]
  [ -x "$HOME/.config/git/hooks/pre-commit" ]
  [ -x "$HOME/.config/git/hooks/commit-msg" ]
}

@test "git cheatsheet helper is deployed and reachable through the alias" {
  [ -x "$HOME/.local/bin/git-cheatsheet" ]
  run env PATH="$HOME/.local/bin:$PATH" git cheatsheet -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: git cheatsheet"* ]]
}

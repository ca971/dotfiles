#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/cheatsheet.bats
# @description Bats tests for the dotfiles quick-reference helper.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         docs/CHEATSHEET.md, justfile
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "dotfiles cheat sheet is deployed and covers daily workflows" {
  [ -x "$HOME/.local/bin/dotfiles-cheatsheet" ]
  grep -q '^## Daily loop' "$repo/docs/CHEATSHEET.md"
  grep -q '^## SSH, signatures and the agent' "$repo/docs/CHEATSHEET.md"
  grep -q '^## Where a change belongs' "$repo/docs/CHEATSHEET.md"
}

@test "dotfiles cheatsheet helper prints, searches and fails clearly" {
  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: dotfiles-cheatsheet"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" --plain
  [ "$status" -eq 0 ]
  [[ "$output" == *"git signing-load"* ]]
  [[ "$output" == *"just doctor"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" "signing-load"
  [ "$status" -eq 0 ]
  [[ "$output" == *"git signing-load"* ]]

  run env DOTFILES_DIR="$repo" "$HOME/.local/bin/dotfiles-cheatsheet" "no-such-cheatsheet-term"
  [ "$status" -ne 0 ]
  [[ "$output" == *"No matches for"* ]]
}

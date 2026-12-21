#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/dot.bats
# @description Bats checks for the small v3 dot CLI and just delegation.
# @author      ca971
# @license     MIT
# @since       2026-12-21
# @see         home/dot_local/bin/executable_dot, docs/DOT.md
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "dot CLI reports version, help, status and themes" {
  dot_bin="$HOME/.local/bin/dot"
  [ -x "$dot_bin" ]

  run env DOTFILES_DIR="$repo" "$dot_bin" version
  [ "$status" -eq 0 ]
  [ "$output" = "dot 3.1.0" ]

  run env DOTFILES_DIR="$repo" "$dot_bin" help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: dot <command>"* ]]
  [[ "$output" == *"dot doctor"* ]]

  run env -u STARSHIP_THEME -u STARSHIP_CONFIG DOTFILES_DIR="$repo" \
    "$dot_bin" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"dotfiles  $repo"* ]]
  [[ "$output" == *"theme     unknown"* ]]

  run env DOTFILES_DIR="$repo" "$dot_bin" theme list
  [ "$status" -eq 0 ]
  [[ "$output" == *"powerline"* ]]
  [[ "$output" == *"minimal"* ]]
  [[ "$output" == *"nerd"* ]]

  run env DOTFILES_DIR="$repo" "$dot_bin" no-such-command
  [ "$status" -ne 0 ]
  [[ "$output" == *"unknown command: no-such-command"* ]]
}

@test "dot CLI delegates just recipes from the repository root" {
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/just" <<'STUB'
#!/bin/sh
printf 'just-cwd=%s\n' "$PWD"
printf 'just-args=%s\n' "$*"
STUB
  chmod +x "$tmp/bin/just"
  cd "$tmp" || return 1

  run env PATH="$tmp/bin:$PATH" DOTFILES_DIR="$repo" \
    "$HOME/.local/bin/dot" doctor
  [ "$status" -eq 0 ]
  [ "$output" = "just-cwd=$repo
just-args=doctor" ]

  run env PATH="$tmp/bin:$PATH" DOTFILES_DIR="$repo" \
    "$HOME/.local/bin/dot" generate extra
  [ "$status" -eq 0 ]
  [ "$output" = "just-cwd=$repo
just-args=generate extra" ]
}

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/mise.bats
# @description Bats tests for the global mise configuration and task
#              deployment.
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

@test "global mise configuration is deployed" {
  [ -f "$HOME/.config/mise/config.toml" ]
  [ -f "$HOME/.config/mise/conf.d/20-tools.toml" ]
  [ -f "$HOME/.config/mise/conf.d/10-profile.toml" ]
  [ -f "$HOME/.config/mise/conf.d/30-task-templates.toml" ]
  [ -f "$HOME/.config/mise/miserc.toml" ]
  [ -f "$HOME/.config/mise/mise.lock" ]
  [ -f "$HOME/.config/mise/README.md" ]
  grep -q '^perl = "5.44"' "$HOME/.config/mise/conf.d/20-tools.toml"
  grep -q 'prerelease = true' "$HOME/.config/mise/conf.d/20-tools.toml"
  grep -q 'pCloud Drive' "$HOME/.config/mise/miserc.toml"
  grep -q '^\[\[tools.perl\]\]' "$HOME/.config/mise/mise.lock"
}

@test "global mise tasks are deployed and executable" {
  [ -x "$HOME/.config/mise/tasks/audit-security" ]
  [ -x "$HOME/.config/mise/tasks/format-all" ]
  [ -x "$HOME/.config/mise/tasks/lint-all" ]
}

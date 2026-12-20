#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/ssh.bats
# @description Bats tests for SSH configuration deployment and private
#              permissions.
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

@test "ssh configuration is deployed with private permissions" {
  [ -n "$(find "$HOME/.ssh" -maxdepth 0 -perm 700 -print)" ]
  [ -n "$(find "$HOME/.ssh/config" -maxdepth 0 -perm 600 -print)" ]
  [ -n "$(find "$HOME/.ssh/config.d/00-defaults.conf" -maxdepth 0 -perm 600 -print)" ]
  [ -f "$HOME/.ssh/allowed_signers" ]
  run grep -E '^[^#].*namespaces="git".*ssh-ed25519 ' "$HOME/.ssh/allowed_signers"
  [ "$status" -eq 0 ]
  while IFS= read -r line; do
    case "$line" in '' | '#'*) continue ;; esac
    [[ "$line" == *'namespaces="git"'* ]]
  done < "$HOME/.ssh/allowed_signers"
  [ -d "$HOME/.ssh/sockets" ]
}

@test "ssh configuration includes the modular fragments and parses" {
  grep -q 'Include ~/.ssh/config.d/\*\.conf' "$HOME/.ssh/config"
  run ssh -G -F "$HOME/.ssh/config" example.com
  [ "$status" -eq 0 ]
}

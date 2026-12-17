#!/usr/bin/env bats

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
  [ -d "$HOME/.ssh/sockets" ]
}

@test "ssh configuration includes the modular fragments and parses" {
  grep -q 'Include ~/.ssh/config.d/\*\.conf' "$HOME/.ssh/config"
  run ssh -G -F "$HOME/.ssh/config" example.com
  [ "$status" -eq 0 ]
}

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
  ! grep -Fq '__dotfiles_omz_snippet plugins/ssh-agent' "$HOME/.config/zsh/plugins-extra.zsh"
  [ -d "$HOME/.ssh/sockets" ]
}

@test "ssh configuration includes the modular fragments and parses" {
  grep -q 'Include ~/.ssh/config.d/\*\.conf' "$HOME/.ssh/config"
  run ssh -G -F "$HOME/.ssh/config" example.com
  [ "$status" -eq 0 ]
}

@test "macOS login shell reuses the launchd agent without spawning another" {
  [ "$(uname -s)" = "Darwin" ] || skip "macOS launchd agent only"
  launchd_socket=$(launchctl getenv SSH_AUTH_SOCK)
  [ -n "$launchd_socket" ]
  mkdir -p "$tmp/fakebin"
  marker="$tmp/ssh-agent-called"
  printf '#!/bin/sh\ntouch "%s"\nexit 0\n' "$marker" > "$tmp/fakebin/ssh-agent"
  chmod +x "$tmp/fakebin/ssh-agent"

  run env -u SSH_AUTH_SOCK -u SSH_AGENT_PID PATH="$tmp/fakebin:$PATH" \
    zsh -f -c 'source "$HOME/.config/zsh/.zprofile"; print -r -- "$SSH_AUTH_SOCK"'
  [ "$status" -eq 0 ]
  [ "$output" = "$launchd_socket" ]
  [ ! -e "$marker" ]
}

@test "git signing-load loads the configured key with a TTL and expires it" {
  export PATH="$HOME/.local/bin:$PATH"
  start_test_ssh_agent || skip "ssh-agent unavailable"
  work="$tmp/signing-load-repo"
  key="$tmp/id_signing_load"
  git init -q "$work"
  ssh-keygen -q -t ed25519 -N 'test-pass' -C signing-load-test -f "$key"
  git -C "$work" config user.signingkey "$key.pub"
  printf '%s\n' '#!/bin/sh' "printf '%s\\n' test-pass" > "$tmp/askpass"
  chmod 700 "$tmp/askpass"
  export GIT_SIGNING_ASKPASS="$tmp/askpass"
  fingerprint=$(ssh-keygen -lf "$key.pub" | awk '{print $2}')

  run git -C "$work" signing-load --ttl 2h
  [ "$status" -eq 0 ]
  [[ "$output" == *"Lifetime set to 02:00:00"* ]]
  run ssh-add -l
  [ "$status" -eq 0 ]
  [[ "$output" == *"$fingerprint"* ]]

  run git -C "$work" signing-load
  [ "$status" -eq 0 ]
  [[ "$output" == *"already loaded"* ]]

  run git -C "$work" signing-load --reload --ttl 1
  [ "$status" -eq 0 ]
  sleep 2
  run ssh-add -l
  [ "$status" -eq 1 ]
  [[ "$output" != *"$fingerprint"* ]]
}

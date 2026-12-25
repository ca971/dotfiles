#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/secrets.bats
# @description Bats tests for age-encrypted dotfile secrets and their boundary.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         docs/SECRETS.md, docs/CHEATSHEET.md
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "age-backed chezmoi config is deployed without an identity in the repo" {
  config="$HOME/.config/chezmoi/chezmoi.toml"
  [ -f "$config" ]
  grep -Fq 'encryption = "age"' "$config"
  grep -Fq 'sourceDir = "~/dotfiles"' "$config"
  grep -Fq 'identities = ["~/.config/age/dotfiles-yubikey.txt"]' "$config"
  grep -Fq 'recipients = [' "$config"
  grep -Fq 'age1tagpq1' "$config"
  run python3 -c 'import os, stat, sys; assert stat.S_IMODE(os.stat(sys.argv[1]).st_mode) == 0o600' "$config"
  [ "$status" -eq 0 ]
  [ ! -e "$HOME/.config/age/dotfiles-yubikey.txt" ]
  run grep -RIl 'AGE-SECRET-KEY' "$repo/home"
  [ "$status" -ne 0 ]
  grep -Fq 'dotfiles-yubikey.txt' "$repo/bootstrap.sh"
  grep -Fq -- '--exclude encrypted' "$repo/bootstrap.sh"
  grep -Fq -- '--exclude encrypted' "$repo/justfile"
}

@test "encrypted sources are ciphertext and are skipped without the identity" {
  for file in \
    "$repo/home/dot_config/git/encrypted_private_local.gitconfig.age" \
    "$repo/home/dot_config/secrets/encrypted_private_ai-keys.sh.age"; do
    [ -f "$file" ]
    [ "$(head -1 "$file")" = '-----BEGIN AGE ENCRYPTED FILE-----' ]
  done
  ! grep -RIlE 'signingkey|OPENAI_API_KEY' "$repo/home/dot_config/git/encrypted_private_local.gitconfig.age" "$repo/home/dot_config/secrets/encrypted_private_ai-keys.sh.age"
  [ ! -e "$HOME/.config/git/local.gitconfig" ]
  [ ! -e "$HOME/.config/secrets/ai-keys.sh" ]
  run chezmoi --source "$repo" verify --exclude encrypted
  [ "$status" -eq 0 ]
}

@test "portable CLI configs and local SSH fragments are now managed" {
  for rel in \
    .config/bat/config \
    .config/bottom/bottom.toml \
    .config/btop/btop.conf \
    .config/cmux/cmux.json \
    .config/fd/ignore \
    .config/gh/config.yml \
    .config/gh-dash/config.yml \
    .config/k9s/aliases.yaml \
    .config/ripgrep/config \
    .config/thefuck/settings.py \
    .ssh/local.d/ssh_config_colima.conf \
    .ssh/local.d/ssh_config_orbstack.conf \
    .ssh/local.d/ssh_config_personal.conf \
    .ssh/local.d/ssh_config_work.conf; do
    [ -f "$HOME/$rel" ]
  done
}

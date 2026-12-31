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
  grep -Fq 'sourceDir = "~/dev/src/github.com/ca971/dotfiles"' "$config"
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
    "$repo/home/dot_config/git/encrypted_private_local.gitconfig.age"; do
    [ -f "$file" ]
    [ "$(head -1 "$file")" = '-----BEGIN AGE ENCRYPTED FILE-----' ]
  done
  ! grep -RIlE 'signingkey|OPENAI_API_KEY' "$repo/home/dot_config/git/encrypted_private_local.gitconfig.age"
  [ ! -e "$HOME/.config/git/local.gitconfig" ]
  [ ! -e "$HOME/.config/secrets/ai-keys.sh" ]
  [ -f "$HOME/.config/secrets/vault.age" ]
  [ "$(head -1 "$HOME/.config/secrets/vault.age")" = 'age-encryption.org/v1' ]
  run chezmoi --source "$repo" verify --exclude encrypted,scripts
  [ "$status" -eq 0 ]
}

@test "dot-secrets: age vault unlocks into a 0600 cache and exports the env" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  work="$tmp/dot-secrets-test"
  mkdir -p "$work"
  age-keygen -o "$work/id.txt" >/dev/null 2>&1
  grep '^# public key' "$work/id.txt" | sed 's/.*: //' >"$work/recipients"
  printf 'DEMO_KEY=sk-test-123\nSTARSHIP_THEME=nerd\n' >"$work/plain.env"
  age -R "$work/recipients" -o "$work/vault.age" "$work/plain.env"
  export DOTFILES_SECRETS_VAULT="$work/vault.age" \
    DOTFILES_SECRETS_IDENTITY="$work/id.txt" \
    DOTFILES_SECRETS_RECIPIENTS="$work/recipients" \
    DOTFILES_SECRETS_CACHE_DIR="$work/cache"

  run "$HOME/.local/bin/dot-secrets" status
  [ "$status" -ne 0 ]
  run "$HOME/.local/bin/dot-secrets" unlock
  [ "$status" -eq 0 ]
  [ -f "$work/cache/env.sh" ]
  run python3 -c 'import os, stat, sys; assert stat.S_IMODE(os.stat(sys.argv[1]).st_mode) == 0o600' "$work/cache/env.sh"
  [ "$status" -eq 0 ]
  run "$HOME/.local/bin/dot-secrets" get STARSHIP_THEME
  [ "$output" = nerd ]
  run "$HOME/.local/bin/dot-secrets" list
  [[ "$output" == *DEMO_KEY* ]]
  run "$HOME/.local/bin/dot-secrets" export --shell zsh
  [[ "$output" == *"export DEMO_KEY='sk-test-123'"* ]]
  run "$HOME/.local/bin/dot-secrets" run -- sh -c 'printf %s "$STARSHIP_THEME"'
  [ "$output" = nerd ]
  run "$HOME/.local/bin/dot-secrets" lock
  [ "$status" -eq 0 ]
  [ ! -e "$work/cache/env.sh" ]
}

@test "dot-secrets: the session cache expires and the shell guard stops exporting" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  work="$tmp/dot-secrets-ttl"
  mkdir -p "$work"
  age-keygen -o "$work/id.txt" >/dev/null 2>&1
  grep '^# public key' "$work/id.txt" | sed 's/.*: //' >"$work/recipients"
  printf 'DEEPSEEK_API_KEY=sk-test-456\n' >"$work/plain.env"
  age -R "$work/recipients" -o "$work/vault.age" "$work/plain.env"
  export DOTFILES_SECRETS_VAULT="$work/vault.age" \
    DOTFILES_SECRETS_IDENTITY="$work/id.txt" \
    DOTFILES_SECRETS_RECIPIENTS="$work/recipients" \
    DOTFILES_SECRETS_CACHE_DIR="$work/cache"

  run "$HOME/.local/bin/dot-secrets" unlock --ttl 1s
  [ "$status" -eq 0 ]
  sleep 2
  run "$HOME/.local/bin/dot-secrets" export --shell zsh
  [ "$status" -ne 0 ]
  run zsh -f -c "source '$work/cache/env.sh'; printf %s \"\${DEEPSEEK_API_KEY:-UNSET}\""
  [ "$output" = UNSET ]
}

@test "dot-secrets: every shell hook loads the env vault" {
  grep -Fq 'dotfiles-secrets' "$HOME/.zshenv"
  grep -Fq 'dotfiles-secrets' "$repo/shells/shared/env.sh"
  grep -Fq 'export --shell fish' "$repo/shells/fish/config.fish"
  grep -Fq 'dot-secrets' "$repo/home/dot_config/nushell/env.nu"
  grep -Fq 'dot-secrets' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  [ -x "$HOME/.local/bin/dot-secrets" ]
  ! grep -Fq 'local/secrets.zsh' "$HOME/.config/zsh/.zshrc"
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

@test "dot-secrets: edit re-encrypts, validates and rejects invalid input" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  work="$tmp/dot-secrets-edit"
  mkdir -p "$work"
  age-keygen -o "$work/id.txt" >/dev/null 2>&1
  grep '^# public key' "$work/id.txt" | sed 's/.*: //' >"$work/recipients"
  printf 'DEMO_KEY=one\n' >"$work/plain.env"
  age -R "$work/recipients" -o "$work/vault.age" "$work/plain.env"
  export DOTFILES_SECRETS_VAULT="$work/vault.age" \
    DOTFILES_SECRETS_IDENTITY="$work/id.txt" \
    DOTFILES_SECRETS_RECIPIENTS="$work/recipients" \
    DOTFILES_SECRETS_CACHE_DIR="$work/cache"

  cat >"$work/editor.sh" <<'EOF'
#!/bin/sh
printf 'EXTRA_KEY=hello\n' >> "$1"
EOF
  chmod +x "$work/editor.sh"
  run env EDITOR="$work/editor.sh" "$HOME/.local/bin/dot-secrets" edit
  [ "$status" -eq 0 ]
  run "$HOME/.local/bin/dot-secrets" unlock
  [ "$status" -eq 0 ]
  run "$HOME/.local/bin/dot-secrets" get EXTRA_KEY
  [ "$output" = hello ]

  cat >"$work/bad-editor.sh" <<'EOF'
#!/bin/sh
printf 'this line is not valid\n' >> "$1"
EOF
  chmod +x "$work/bad-editor.sh"
  run env EDITOR="$work/bad-editor.sh" "$HOME/.local/bin/dot-secrets" edit
  [ "$status" -ne 0 ]
  run "$HOME/.local/bin/dot-secrets" get EXTRA_KEY
  [ "$output" = hello ]
}

@test "the secrets directory is deployed private (700)" {
  run python3 -c 'import os, stat, sys; assert stat.S_IMODE(os.stat(sys.argv[1]).st_mode) == 0o700' "$HOME/.config/secrets"
  [ "$status" -eq 0 ]
}

@test "dot-secrets audit reports a clean temporary vault" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  work="$tmp/dot-secrets-audit"
  mkdir -p "$work"
  chmod 700 "$work"
  age-keygen -o "$work/id.txt" >/dev/null 2>&1
  age-keygen -o "$work/id2.txt" >/dev/null 2>&1
  grep '^# public key' "$work/id.txt" "$work/id2.txt" | sed 's/.*: //' >"$work/recipients"
  printf 'DEMO_KEY=sk-test-123\n' >"$work/plain.env"
  age -R "$work/recipients" -o "$work/vault.age" "$work/plain.env"
  chmod 600 "$work/vault.age"
  export DOTFILES_SECRETS_VAULT="$work/vault.age" \
    DOTFILES_SECRETS_IDENTITY="$work/id.txt" \
    DOTFILES_SECRETS_RECIPIENTS="$work/recipients" \
    DOTFILES_SECRETS_CACHE_DIR="$work/cache" \
    DOTFILES_DIR="$work/no-repo"

  run "$HOME/.local/bin/dot-secrets" audit
  [ "$status" -eq 0 ]
  [[ "$output" == *"audit OK"* ]]
  [[ "$output" == *"ciphertext   : age"* ]]

  printf 'not an age file\n' >"$work/vault.age"
  run "$HOME/.local/bin/dot-secrets" audit
  [ "$status" -ne 0 ]
  [[ "$output" == *"not an age ciphertext"* ]]
}

@test "dot-secrets: unlock and status hint when the shell has no vault variables" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  work="$tmp/dot-secrets-hint"
  mkdir -p "$work"
  age-keygen -o "$work/id.txt" >/dev/null 2>&1
  grep '^# public key' "$work/id.txt" | sed 's/.*: //' >"$work/recipients"
  printf 'DEMO_KEY=sk-test-123\n' >"$work/plain.env"
  age -R "$work/recipients" -o "$work/vault.age" "$work/plain.env"
  export DOTFILES_SECRETS_VAULT="$work/vault.age" \
    DOTFILES_SECRETS_IDENTITY="$work/id.txt" \
    DOTFILES_SECRETS_RECIPIENTS="$work/recipients" \
    DOTFILES_SECRETS_CACHE_DIR="$work/cache"

  run "$HOME/.local/bin/dot-secrets" unlock
  [ "$status" -eq 0 ]
  [[ "$output" == *'eval "$(dot-secrets export)"'* ]]
  run "$HOME/.local/bin/dot-secrets" status
  [ "$status" -eq 0 ]
  [[ "$output" == *"this shell has no vault variables"* ]]
}

@test "dot-secrets: the shell wrappers reload the vault after unlock" {
  command -v age >/dev/null 2>&1 || skip "age is not installed"
  work="$tmp/dot-secrets-wrapper"
  mkdir -p "$work"
  age-keygen -o "$work/id.txt" >/dev/null 2>&1
  grep '^# public key' "$work/id.txt" | sed 's/.*: //' >"$work/recipients"
  printf 'DEMO_KEY=sk-test-123\n' >"$work/plain.env"
  age -R "$work/recipients" -o "$work/vault.age" "$work/plain.env"
  export DOTFILES_SECRETS_VAULT="$work/vault.age" \
    DOTFILES_SECRETS_IDENTITY="$work/id.txt" \
    DOTFILES_SECRETS_RECIPIENTS="$work/recipients" \
    DOTFILES_SECRETS_CACHE_DIR="$work/cache"

  run env DOTFILES_DIR="$repo" TERM=xterm-256color zsh -ic 'dot-secrets unlock >/dev/null 2>&1; printf "KEY=%s" "${DEMO_KEY:-UNSET}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"KEY=sk-test-123"* ]]

  run env DOTFILES_DIR="$repo" TERM=xterm-256color fish -ic 'dot-secrets unlock >/dev/null 2>&1; printf "KEY=%s" $DEMO_KEY'
  [ "$status" -eq 0 ]
  [[ "$output" == *"KEY=sk-test-123"* ]]

  run env DOTFILES_DIR="$repo" TERM=xterm-256color bash -ic 'dot-secrets unlock >/dev/null 2>&1; printf "KEY=%s" "${DEMO_KEY:-UNSET}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"KEY=sk-test-123"* ]]
}

@test "WezTerm secrets use the dot-secrets cache, not local/secrets.lua" {
  grep -Fq 'dotsecrets' "$repo/home/dot_config/wezterm/lib/secrets.lua"
  grep -Fq 'dotsecrets = true' "$repo/home/dot_config/wezterm/core/settings.lua"
  ! grep -Fq 'localfile' "$repo/home/dot_config/wezterm/lib/secrets.lua"
  grep -Fq 'secrets.lua is not supported' "$repo/scripts/validate-local-overrides.sh"
  [ ! -e "$repo/local/wezterm/secrets.lua" ]
}

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/apply.bats
# @description Bats tests for the bootstrap and dotfiles application
#              workflow.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH= cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3.XXXXXX")
  export HOME="$tmp"
  export XDG_CONFIG_HOME="$tmp/.config"
  export XDG_DATA_HOME="$tmp/.local/share"
  export XDG_CACHE_HOME="$tmp/.cache"
  export XDG_STATE_HOME="$tmp/.local/state"
}

teardown() {
  rm -rf "$tmp"
}

@test "bootstrap has valid shell syntax" {
  run sh -n "$repo/bootstrap.sh"
  [ "$status" -eq 0 ]
}

@test "bootstrap is executable" {
  [ -x "$repo/bootstrap.sh" ]
}

@test "bootstrap installs mise Perl before the rest of the global toolchain" {
  perl_line=$(grep -nF 'mise install --locked perl' "$repo/bootstrap.sh" | cut -d: -f1)
  full_line=$(grep -nF 'mise install --locked' "$repo/bootstrap.sh" | tail -1 | cut -d: -f1)
  [ -n "$perl_line" ]
  [ "$perl_line" -lt "$full_line" ]
  grep -Fq 'mise bin-paths perl' "$repo/bootstrap.sh"
}

@test "install.sh has valid shell syntax" {
  run bash -n "$repo/install.sh"
  [ "$status" -eq 0 ]
}

@test "managed zsh files have valid syntax" {
  run zsh -n "$repo/home/dot_zshenv"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zshrc"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/generated/env.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/generated/aliases.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/generated/init.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/generated/plugins.zsh"
  [ "$status" -eq 0 ]
}

@test "chezmoi applies the minimal zsh files into an isolated HOME" {
  run chezmoi --source "$repo" apply --exclude encrypted,scripts
  [ "$status" -eq 0 ]
  [ -f "$HOME/.zshenv" ]
  [ -f "$HOME/.bash_profile" ]
  [ -f "$HOME/.bashrc" ]
  [ -f "$HOME/.config/zsh/.zshrc" ]
  [ -f "$HOME/.config/zsh/.zprofile" ]
  [ -f "$HOME/.config/zsh/.zlogin" ]
  [ -f "$HOME/.config/zsh/.zlogout" ]
  [ -f "$HOME/.config/zsh/plugins-extra.zsh" ]
  [ -f "$HOME/.config/zsh/lazy-tools.zsh" ]
  [ -f "$HOME/.config/fish/config.fish" ]
  [ -f "$HOME/.config/nushell/config.nu" ]
  [ -f "$HOME/.config/nushell/env.nu" ]
  grep -q 'ZDOTDIR' "$HOME/.zshenv"
  [ -f "$HOME/.config/zsh/generated/env.zsh" ]
  [ -f "$HOME/.config/zsh/generated/aliases.zsh" ]
  [ -f "$HOME/.config/zsh/generated/init.zsh" ]
  [ -f "$HOME/.config/zsh/generated/plugins.zsh" ]
  grep -q 'generated/env.zsh' "$HOME/.zshenv"
  grep -q 'generated/aliases.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'generated/init.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'generated/plugins.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'plugins-extra.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'lazy-tools.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'tools/\*.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q '_helpers.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'functions/\*.zsh' "$HOME/.config/zsh/lazy-tools.zsh"
  grep -q 'path.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'core/\*.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'local/local.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'dotfiles-secrets' "$HOME/.zshenv"
  grep -q 'themes/starship-selector.sh' "$HOME/.config/zsh/.zshrc"
  grep -q 'themes/fzf-theme.zsh' "$HOME/.config/zsh/.zshrc"
  grep -q 'compat/${_dotfiles_generated}.zsh' "$HOME/.config/zsh/.zshrc"
  for file in colors highlights icons; do
    [ -f "$repo/compat/${file}.zsh" ]
  done
}

@test "apply is idempotent" {
  run chezmoi --source "$repo" apply --exclude encrypted,scripts
  [ "$status" -eq 0 ]
  run chezmoi --source "$repo" verify --exclude encrypted,scripts
  [ "$status" -eq 0 ]
}

@test "bootstrap supports a --fast path that skips package phases" {
  run sh -n "$repo/bootstrap.sh"
  [ "$status" -eq 0 ]
  grep -Fq -- '--fast' "$repo/bootstrap.sh"
  grep -Fq -- '--full' "$repo/bootstrap.sh"
  grep -Fq 'DOTFILES_PREREQUISITES_DONE=1' "$repo/bootstrap.sh"
  grep -Fq 'DOTFILES_SKIP_PACKAGES=1' "$repo/bootstrap.sh"
  fast_line=$(grep -nF -- '--fast)' "$repo/bootstrap.sh" | head -1 | cut -d: -f1)
  prereq_line=$(grep -nF 'install-prerequisites.sh' "$repo/bootstrap.sh" | head -1 | cut -d: -f1)
  [ -n "$fast_line" ]
  [ -n "$prereq_line" ]
  [ "$fast_line" -lt "$prereq_line" ]
}

@test "bootstrap documents the non-interactive missing-age path" {
  run sh -n "$repo/bootstrap.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'age identity missing; applying non-encrypted files only.' "$repo/bootstrap.sh"
  grep -Fq 'apply --exclude encrypted' "$repo/bootstrap.sh"
  grep -Fq 'DOTFILES_SKIP_PACKAGES' "$repo/bootstrap.sh"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/README.md"
  grep -Fq 'DOTFILES_SKIP_ENCRYPTED' "$repo/docs/WORKFLOW.md"
}

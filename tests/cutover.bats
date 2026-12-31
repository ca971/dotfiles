#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/cutover.bats
# @description Bats tests for legacy symlink cleanup and cutover safety.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-cutover.XXXXXX")
  export HOME="$tmp"
  checkout="$HOME/dev/src/github.com/ca971/dotfiles"
  mkdir -p "$checkout" "$HOME/.config/fish" "$HOME/.config/nushell"
  mkdir -p "$HOME/.local/share/gnupg" "$HOME/.ssh/config.d"
  printf 'home\n' > "$checkout/.chezmoiroot"
  : > "$checkout/bootstrap.sh"
}

teardown() {
  rm -rf "$tmp"
}

@test "cutover link cleanup is a dry-run by default and preserves directories" {
  ln -s "$HOME/dotfiles/shells/bash/.bashrc" "$HOME/.bashrc"
  ln -s "$HOME/dotfiles/shells/fish/config.fish" "$HOME/.config/fish/config.fish"
  ln -s "$HOME/dotfiles/home/dot_config/nushell/config.nu" "$HOME/.config/nushell/config.nu"
  ln -s "$HOME/dotfiles/config/gpg/gpg.conf" "$HOME/.local/share/gnupg/gpg.conf"
  printf 'keep me\n' > "$HOME/.config/fish/settings"

  run "$repo/scripts/cutover-symlink-cleanup.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"would unlink"* ]]
  [ -L "$HOME/.bashrc" ]
  [ -L "$HOME/.config/fish/config.fish" ]
  [ -L "$HOME/.config/nushell/config.nu" ]
  [ -L "$HOME/.local/share/gnupg/gpg.conf" ]

  run "$repo/scripts/cutover-symlink-cleanup.sh" --apply
  [ "$status" -eq 0 ]
  [ ! -L "$HOME/.bashrc" ]
  [ ! -L "$HOME/.config/fish/config.fish" ]
  [ ! -L "$HOME/.config/nushell/config.nu" ]
  [ ! -L "$HOME/.local/share/gnupg/gpg.conf" ]
  [ -d "$HOME/.config/fish" ]
  [ -d "$HOME/.config/nushell" ]
  [ -f "$HOME/.config/fish/settings" ]
}

@test "cutover link cleanup refuses apply when the canonical checkout is not v3" {
  rm -f "$checkout/.chezmoiroot"
  run "$repo/scripts/cutover-symlink-cleanup.sh" --apply
  [ "$status" -ne 0 ]
  [[ "$output" == *"Refusing to apply"* ]]
}

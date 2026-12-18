#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/shell.bats
# @description Bats tests for shell integration, syntax, and compatibility
#              trees.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "managed zsh core files have valid syntax" {
  run zsh -n "$repo/home/dot_config/zsh/path.zsh"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zprofile"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zlogin"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/dot_zlogout"
  [ "$status" -eq 0 ]
  run zsh -n "$repo/home/dot_config/zsh/plugins-extra.zsh"
  [ "$status" -eq 0 ]
  for file in "$repo"/home/dot_config/zsh/core/*.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/home/dot_config/zsh/platform/*.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/tools/*.zsh "$repo"/functions/*.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/generated/colors.zsh "$repo"/generated/highlights.zsh "$repo"/generated/icons.zsh; do
    run zsh -n "$file"
    [ "$status" -eq 0 ]
  done
  for file in "$repo"/home/dot_bash_profile "$repo"/home/dot_bashrc \
              "$repo"/shells/bash/.bash_profile "$repo"/shells/bash/.bashrc; do
    run bash -n "$file"
    [ "$status" -eq 0 ]
  done
}

@test "zsh core modules load in an isolated environment" {
  # Host Homebrew completions are not part of this repository and can make
  # compinit abort in non-interactive mode on the CI runner.
  run env -u ZSH_DATA_DIR -u ZSH_CACHE_DIR -u ZSH_STATE_DIR \
    -u ZSH_PLATFORM -u ZSH_IS_ROOT \
    -u HOMEBREW_PREFIX \
    HOME="$HOME" \
    ZDOTDIR="$HOME/.config/zsh" \
    XDG_CONFIG_HOME="$HOME/.config" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_CACHE_HOME="$HOME/.cache" \
    XDG_STATE_HOME="$HOME/.local/state" \
    zsh -fc '
      set -e
      source "$HOME/.config/zsh/core/00-platform.zsh"
      source "$HOME/.config/zsh/path.zsh"
      source "$HOME/.config/zsh/core/03-history.zsh"
      source "$HOME/.config/zsh/core/04-completion.zsh"
      print -r -- "$ZSH_PLATFORM|$HISTFILE|$ZSH_STATE_DIR"
    '
  [ "$status" -eq 0 ]
  [[ "$output" == *"$HOME/.local/state/zsh/history"* ]]
}

@test "hclean rewrites history with private permissions" {
  run env -u ZSH_DATA_DIR -u ZSH_CACHE_DIR -u ZSH_STATE_DIR \
    -u ZSH_PLATFORM -u ZSH_IS_ROOT \
    -u HOMEBREW_PREFIX \
    HOME="$HOME" \
    ZDOTDIR="$HOME/.config/zsh" \
    XDG_CONFIG_HOME="$HOME/.config" \
    XDG_DATA_HOME="$HOME/.local/share" \
    XDG_CACHE_HOME="$HOME/.cache" \
    XDG_STATE_HOME="$HOME/.local/state" \
    zsh -fc '
      set -e
      umask 022
      source "$HOME/.config/zsh/core/00-platform.zsh"
      source "$HOME/.config/zsh/core/03-history.zsh"
      mkdir -p "${HISTFILE:h}"
      printf "one\ntwo\none\n" > "$HISTFILE"
      chmod 600 "$HISTFILE"
      hclean >/dev/null
      [[ "$(wc -l < "$HISTFILE" | tr -d " ")" -eq 2 ]]
      grep -Fqx one "$HISTFILE"
      grep -Fqx two "$HISTFILE"
      if stat -c "%a" "$HISTFILE" >/dev/null 2>&1; then
        mode=$(stat -c "%a" "$HISTFILE")
      else
        mode=$(stat -f "%Lp" "$HISTFILE")
      fi
      [[ "$mode" == "600" ]]
    '
  [ "$status" -eq 0 ]
}

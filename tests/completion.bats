#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/completion.bats
# @description Bats checks for the zsh dot command completion.
# @author      ca971
# @license     MIT
# @since       2026-12-21
# @see         home/dot_config/zsh/completions/_dot, docs/DOT.md
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "zsh dot completion covers commands, actions and dynamic arguments" {
  [ -r "$HOME/.config/zsh/completions/_dot" ]

  probe="$tmp/dot-completion-probe.zsh"
  cat > "$probe" <<'ZSH'
_describe() {
  local array_name=${@[-1]}
  print -r -- "DESCRIBE $array_name"
  print -rl -- "${(@P)array_name}"
}
_values() { print -r -- "VALUES $*"; }
_files() { print -r -- "FILES $*"; }
_message() { print -r -- "MESSAGE $*"; }
_ssh_hosts() { print -r -- "SSH_HOSTS"; }

words=(dot); CURRENT=1
source "$1"

words=(dot ""); CURRENT=2; _dot
words=(dot theme ""); CURRENT=3; _dot
words=(dot ssh ""); CURRENT=3; _dot
words=(dot ssh edit ""); CURRENT=4; _dot
words=(dot nix shell ""); CURRENT=4; _dot
words=(dot terminal info ""); CURRENT=4; _dot
words=(dot editor info ""); CURRENT=4; _dot
words=(dot restore ""); CURRENT=3; _dot
ZSH

  run env DOTFILES_DIR="$repo" zsh -f "$probe" \
    "$HOME/.config/zsh/completions/_dot"
  [ "$status" -eq 0 ]

  for command in info status doctor shells tools theme generate link unlink \
    edit ssh secret git-sign nix update upgrade clean backup restore benchmark \
    profile alias path color diff log cd version help terminal editor gpg; do
    [[ "$output" == *"$command:"* ]] || {
      echo "missing top-level completion: $command"
      return 1
    }
  done

  [[ "$output" == *"i:Alias for info"* ]]
  [[ "$output" == *"VALUES theme action powerline minimal nerd list ls l preview p"* ]]
  [[ "$output" == *"ssh action info keys edit add test rebuild load generate delete copy fix agent backup restore backups audit age rotate scan"* ]]
  [[ "$output" == *"VALUES language python node rust go"* ]]
  [[ "$output" == *"VALUES terminal ghostty wezterm kitty alacritty iterm"* ]]
  [[ "$output" == *"VALUES editor neovim nvim vim helix hx all"* ]]
  [[ "$output" == *"SSH_HOSTS"* ]]
  [[ "$output" == *"FILES -W"* ]]
  [[ "$output" == *".dotfiles-backups"* ]]

  run env ZDOTDIR="$XDG_CONFIG_HOME/zsh" DOTFILES_DIR="$repo" \
    TERM=xterm-256color zsh -ic 'print -r -- "comp=${_comps[dot]:-<unset>}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"comp=_dot"* ]]
}

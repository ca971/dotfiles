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

@test "zsh dot completion covers current commands and theme actions" {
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

words=(dot); CURRENT=1
source "$1"

words=(dot ""); CURRENT=2; _dot
words=(dot theme ""); CURRENT=3; _dot
words=(dot edit ""); CURRENT=3; _dot
words=(dot path ""); CURRENT=3; _dot
ZSH

  run env DOTFILES_DIR="$repo" zsh -f "$probe" \
    "$HOME/.config/zsh/completions/_dot"
  [ "$status" -eq 0 ]

  for command in help version status info doctor check plan apply generate \
    theme edit path cheatsheet cd; do
    [[ "$output" == *"$command:"* ]] || {
      echo "missing top-level completion: $command"
      return 1
    }
  done
  [[ "$output" != *"ssh:"* ]]
  [[ "$output" != *"nix:"* ]]

  [[ "$output" == *"i:Alias for status"* ]]
  [[ "$output" == *"VALUES theme action powerline minimal nerd list ls l preview p"* ]]
  [[ "$output" == *"VALUES pathshow option --check --raw --help -h"* ]]
  [[ "$output" == *"FILES -W"* ]]

  run env ZDOTDIR="$XDG_CONFIG_HOME/zsh" DOTFILES_DIR="$repo" \
    TERM=xterm-256color zsh -ic 'print -r -- "comp=${_comps[dot]:-<unset>}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"comp=_dot"* ]]
}

@test "every dotfiles CLI has a zsh completion bound by the loop" {
  for cmd in dot dot-secrets dotfiles-cheatsheet git-cheatsheet git-confirm \
    git-hooks git-signing-doctor git-signing-load herdr-move-workspace pathshow; do
    [ -r "$HOME/.config/zsh/completions/_$cmd" ]
    [ "$(head -1 "$HOME/.config/zsh/completions/_$cmd")" = "#compdef $cmd" ]
  done
  [ -r "$HOME/.config/zsh/completions/_dkprune" ]
  grep -Fq 'for _dotfiles_comp in "${ZDOTDIR}/completions"/_*(N)' "$HOME/.config/zsh/core/04-completion.zsh"
  run env ZDOTDIR="$XDG_CONFIG_HOME/zsh" DOTFILES_DIR="$repo" TERM=xterm-256color zsh -ic 'print -r -- "comp=${_comps[dot-secrets]:-<unset>} ${_comps[git-hooks]:-<unset>} ${_comps[pathshow]:-<unset>} ${_comps[dkprune]:-<unset>}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"comp=_dot-secrets _git-hooks _pathshow _dkprune"* ]]
}

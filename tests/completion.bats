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
  # Completion tests do not exercise zinit; stub it so the isolated HOME never
  # clones plugins or fetches snippets over the network.
  mkdir -p "$XDG_DATA_HOME/zinit/zinit.git"
  printf 'zinit() { :; }\n' >"$XDG_DATA_HOME/zinit/zinit.git/zinit.zsh"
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
  [[ "$output" == *"VALUES theme action powerline minimal nerd list ls l preview p palette pal separator sep"* ]]
  [[ "$output" == *"VALUES pathshow option --check --raw --help -h"* ]]
  [[ "$output" == *"FILES -W"* ]]

  run env ZDOTDIR="$XDG_CONFIG_HOME/zsh" DOTFILES_DIR="$repo" \
    DOTFILES_ZSH_SKIP_COMPINIT_AUDIT=1 TERM=xterm-256color zsh -ic 'print -r -- "comp=${_comps[dot]:-<unset>}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"comp=_dot"* ]]
}

@test "every dotfiles CLI has a zsh completion bound" {
  for cmd in dot dot-secrets dotfiles-cheatsheet dotfiles-aliases git-cheatsheet \
    git-confirm git-hooks git-signing-doctor git-signing-load \
    herdr-move-workspace pathshow; do
    [ -r "$HOME/.config/zsh/completions/_$cmd" ]
    [ "$(head -1 "$HOME/.config/zsh/completions/_$cmd")" = "#compdef $cmd" ]
  done
  [ -r "$HOME/.config/zsh/completions/_dkprune" ]
  grep -Fq 'for _dotfiles_comp in "${ZDOTDIR}/completions"/_*(N)' "$HOME/.config/zsh/core/04-completion.zsh"
  run env ZDOTDIR="$XDG_CONFIG_HOME/zsh" DOTFILES_DIR="$repo" DOTFILES_ZSH_SKIP_COMPINIT_AUDIT=1 TERM=xterm-256color zsh -ic 'print -r -- "comp=${_comps[dot-secrets]:-<unset>} ${_comps[git-hooks]:-<unset>} ${_comps[pathshow]:-<unset>} ${_comps[dkprune]:-<unset>}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"comp=_dot-secrets _git-hooks _pathshow _dkprune"* ]]
}

@test "completion audit: every CLI has a completion; git subcommands get _git_<sub> autoloads" {
  for f in "$repo"/home/dot_local/bin/executable_*; do
    name="${f##*/}"
    name="${name#executable_}"
    comp="$repo/home/dot_config/zsh/completions/_$name"
    [ -f "$comp" ] || { echo "missing completion for $name"; return 1; }
    [ "$(head -1 "$comp")" = "#compdef $name" ] || { echo "bad compdef for $name"; return 1; }
  done
  for c in git-cheatsheet git-confirm git-hooks git-signing-doctor git-signing-load; do
    base="${c#git-}"
    us="${base//-/_}"
    [ -f "$repo/home/dot_config/zsh/completions/_git_$us" ] || { echo "missing _git_$us"; return 1; }
    grep -Fq "_git_$us()" "$repo/home/dot_config/zsh/completions/_git_$us" || return 1
  done
  for sub in unlock lock status export run get list edit check audit; do
    grep -Fq "'$sub:" "$repo/home/dot_config/zsh/completions/_dot-secrets" || { echo "dot-secrets completion missing $sub"; return 1; }
  done
  for sub in help version status doctor check plan apply generate update theme edit path cheatsheet cd; do
    grep -Fq "'$sub:" "$repo/home/dot_config/zsh/completions/_dot" || { echo "dot completion missing $sub"; return 1; }
  done
  run env ZDOTDIR="$XDG_CONFIG_HOME/zsh" DOTFILES_DIR="$repo" DOTFILES_ZSH_SKIP_COMPINIT_AUDIT=1 TERM=xterm-256color zsh -ic 'print -r -- "fn=$+functions[_git_hooks] comp=${_comps[git-hooks]:-none}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"fn=1 comp=_git-hooks"* ]]
}

@test "fish dot completion covers theme actions and palette values" {
  command -v fish >/dev/null || skip "fish is not installed"
  run env DOTFILES_DIR="$repo" fish -ic 'complete -C "dot theme " | string join " "'
  [ "$status" -eq 0 ]
  [[ "$output" == *"palette"* ]]
  [[ "$output" == *"separator"* ]]

  run env DOTFILES_DIR="$repo" fish -ic 'complete -C "dot theme palette " | string join " "'
  [ "$status" -eq 0 ]
  [[ "$output" == *"tokyonight"* ]]
  [[ "$output" == *"gruvbox_material"* ]]

  run env DOTFILES_DIR="$repo" fish -ic 'complete -C "dot theme separator " | string join " "'
  [ "$status" -eq 0 ]
  [[ "$output" == *"slant"* ]]
  [[ "$output" == *"round"* ]]
}

@test "bash dot completion covers theme actions and palette values" {
  command -v bash >/dev/null || skip "bash is not installed"
  run env DOTFILES_DIR="$repo" bash -ic 'COMP_WORDS=(dot theme ""); COMP_CWORD=2; _dot_complete; printf "%s\n" "${COMPREPLY[@]}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"palette"* ]]
  [[ "$output" == *"separator"* ]]

  run env DOTFILES_DIR="$repo" bash -ic 'COMP_WORDS=(dot theme palette ""); COMP_CWORD=3; _dot_complete; printf "%s\n" "${COMPREPLY[@]}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"tokyonight"* ]]

  run env DOTFILES_DIR="$repo" bash -ic 'COMP_WORDS=(dot theme separator ""); COMP_CWORD=3; _dot_complete; printf "%s\n" "${COMPREPLY[@]}"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"round"* ]]
}

@test "nushell dot completion covers theme actions and palette values" {
  command -v nu >/dev/null || skip "nu is not installed"
  run nu --login -c 'let c = $env.config.completions.external.completer; do $c ["dot" "theme" ""] | get value | str join " " | print'
  [ "$status" -eq 0 ]
  [[ "$output" == *"palette"* ]]
  [[ "$output" == *"separator"* ]]

  run nu --login -c 'let c = $env.config.completions.external.completer; do $c ["dot" "theme" "palette" ""] | get value | str join " " | print'
  [ "$status" -eq 0 ]
  [[ "$output" == *"tokyonight"* ]]
}

@test "PowerShell dot completion covers theme actions and palette values" {
  command -v pwsh >/dev/null || skip "pwsh is not installed"
  run pwsh -NoLogo -Command '$s="dot theme "; TabExpansion2 -inputScript $s -cursorColumn $s.Length | ForEach-Object { $_.CompletionMatches } | ForEach-Object { $_.CompletionText }'
  [ "$status" -eq 0 ]
  [[ "$output" == *"palette"* ]]
  [[ "$output" == *"separator"* ]]

  run pwsh -NoLogo -Command '$s="dot theme palette "; TabExpansion2 -inputScript $s -cursorColumn $s.Length | ForEach-Object { $_.CompletionMatches } | ForEach-Object { $_.CompletionText }'
  [ "$status" -eq 0 ]
  [[ "$output" == *"tokyonight"* ]]
}

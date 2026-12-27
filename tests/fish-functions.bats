#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/fish-functions.bats
# @description Bats checks for the fish power-user functions.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/FISH.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "fish power-user functions are deployed and autoload" {
  command -v fish >/dev/null || skip "fish is not installed"
  for f in extract mkcd timer notify tempd trash httpstatus nato rn uuid genpass gwip gunwip gbda ports myip fish_title fish_command_not_found; do
    [ -f "$HOME/.config/fish/functions/$f.fish" ] || return 1
  done
  run fish -c 'type -q extract; and type -q mkcd; and type -q timer; and type -q notify; and type -q tempd; and type -q trash; and type -q httpstatus; and type -q nato; and type -q rn; and type -q uuid; and type -q genpass; and type -q gwip; and type -q gunwip; and type -q gbda; and type -q ports; and type -q myip; and type -q fish_title; and type -q fish_command_not_found; and echo ALL'
  [ "$status" -eq 0 ]
  [[ "$output" == *ALL* ]]
}

@test "fish helper functions behave" {
  command -v fish >/dev/null || skip "fish is not installed"
  run fish -c 'httpstatus 404'
  [ "$output" = '404 Not Found' ]
  run fish -c 'nato hi'
  [ "$output" = $'hotel\nindia' ]
  run fish -c 'uuid'
  [[ "$output" =~ ^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$ ]]
  run fish -c 'genpass 12'
  [ "${#output}" -eq 12 ]
  run fish -c 'httpstatus 999'
  [ "$status" -ne 0 ]
}

@test "fish extract, mkcd, tempd and trash work" {
  command -v fish >/dev/null || skip "fish is not installed"
  work="$tmp/fish-func"
  mkdir -p "$work/src"
  echo hello >"$work/src/a.txt"
  tar -czf "$work/sample.tar.gz" -C "$work" src
  rm -rf "$work/src"
  run fish -c "cd '$work'; extract sample.tar.gz"
  [ "$status" -eq 0 ]
  [ "$(cat "$work/src/a.txt")" = hello ]
  run fish -c "cd '$work'; mkcd sub/dir; pwd"
  [ "$status" -eq 0 ]
  [[ "$output" == *"/sub/dir" ]]
  run fish -c "cd '$work'; tempd"
  [ "$status" -eq 0 ]
  touch "$work/junk.txt"
  run fish -c "cd '$work'; trash junk.txt"
  [ "$status" -eq 0 ]
  [ ! -e "$work/junk.txt" ]
  if [ "$(uname)" = Darwin ]; then
    [ -e "$HOME/.Trash/junk.txt" ]
  else
    [ -e "$XDG_DATA_HOME/Trash/files/junk.txt" ]
  fi
}

@test "fish forgit aliases are renamed where the dotfiles own the name" {
  [ -f "$HOME/.config/fish/conf.d/00-fish-plugin-config.fish" ]
  grep -q 'set -gx forgit_add fga' "$HOME/.config/fish/conf.d/00-fish-plugin-config.fish"
  grep -q 'set -gx forgit_diff fgd' "$HOME/.config/fish/conf.d/00-fish-plugin-config.fish"
  grep -q 'set -gx forgit_worktree fgwt' "$HOME/.config/fish/conf.d/00-fish-plugin-config.fish"
}

@test "fish tmux helpers are deployed (tks, tssh, mssh, tmuxp-*)" {
  command -v fish >/dev/null || skip "fish is not installed"
  for f in tks tmuxp-init tmuxp-save tmuxp-edit tssh mssh _remote_tmux_connect; do
    [ -f "$HOME/.config/fish/functions/$f.fish" ] || return 1
  done
  run fish -c 'type -q tks; and type -q tssh; and type -q mssh; and type -q tmuxp-init; and type -q tmuxp-save; and type -q tmuxp-edit; and echo ALL'
  [ "$status" -eq 0 ]
  [[ "$output" == *ALL* ]]
}

@test "fish tmux helpers validate arguments and tmuxp-init works" {
  command -v fish >/dev/null || skip "fish is not installed"
  run fish -c 'tssh'
  [ "$status" -eq 2 ]
  run fish -c 'tssh -bad'
  [ "$status" -eq 2 ]
  run fish -c '_remote_tmux_connect ssh host "bad session"'
  [ "$status" -eq 2 ]
  work="$tmp/tmuxp-fish"
  mkdir -p "$work"
  run fish -c "cd '$work'; tmuxp-init"
  [ "$status" -eq 0 ]
  [ -f "$work/.tmuxp.yaml" ]
  run fish -c "cd '$work'; tmuxp-init"
  [ "$status" -ne 0 ]
}

@test "fish long aliases are functions and complex aliases are ported" {
  command -v fish >/dev/null || skip "fish is not installed"
  grep -Fq 'function ll --wraps eza' "$repo/shells/fish/generated/aliases.fish"
  run env DOTFILES_DIR="$repo" fish -ic 'functions -q ll; and not abbr -q ll; and echo LL_FN'
  [ "$status" -eq 0 ]
  [[ "$output" == *LL_FN* ]]
  run env DOTFILES_DIR="$repo" fish -ic 'for f in reload cdc cdz psg topmem topcpu usage dirsize dev work lab infra dt lnk glg brewup ruby-fix aptup aptfull aptclean dnfclean; type -q $f; or exit 1; end; echo COMPLEX_OK'
  [ "$status" -eq 0 ]
  [[ "$output" == *COMPLEX_OK* ]]
}

@test "fish imports local.env natively without a bash bridge" {
  command -v fish >/dev/null || skip "fish is not installed"
  ! grep -Fq 'bash --noprofile' "$repo/shells/fish/config.fish"
  file="$tmp/local.env"
  printf 'export DOTFILES_T_FOO="bar baz"\nexport DOTFILES_T_NUM=42\n' >"$file"
  run env DOTFILES_DIR="$repo" fish -ic "__dotfiles_import_local_env '$file'; echo FOO=\$DOTFILES_T_FOO NUM=\$DOTFILES_T_NUM"
  [ "$status" -eq 0 ]
  [[ "$output" == *'FOO=bar baz NUM=42'* ]]
}

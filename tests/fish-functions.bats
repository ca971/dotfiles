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

@test "fish completions for the dotfiles commands are deployed" {
  command -v fish >/dev/null || skip "fish is not installed"
  for c in dot dot-secrets tssh mssh httpstatus tmuxp-init tmuxp-save tmuxp-edit pathshow; do
    [ -f "$HOME/.config/fish/completions/$c.fish" ] || return 1
  done
  run env DOTFILES_DIR="$repo" fish -ic 'complete -C "dot " | string match -q "*status*"; and echo DOT_OK'
  [ "$status" -eq 0 ]
  [[ "$output" == *DOT_OK* ]]
}

@test "fish custom key bindings and optional vi mode are wired" {
  command -v fish >/dev/null || skip "fish is not installed"
  grep -Fq 'fish_vi_key_bindings' "$repo/shells/fish/config.fish"
  run env DOTFILES_DIR="$repo" fish -ic 'fish_user_key_bindings; bind alt-z | string match -q "*commandline*"; and echo BIND_OK'
  [ "$status" -eq 0 ]
  [[ "$output" == *BIND_OK* ]]
}

@test "fish ports the zsh helper library (coverage)" {
  py="$tmp/fish-coverage.py"
  cat >"$py" <<'PY'
import re, glob, os, sys
repo = sys.argv[1]
zsh = set()
for f in glob.glob(os.path.join(repo, "functions", "*.zsh")):
    for line in open(f):
        m = re.match(r"\s*function\s+([A-Za-z0-9_.-]+)", line)
        if m: zsh.add(m.group(1))
fish = {n[:-5] for n in os.listdir(os.path.join(repo, "home/dot_config/fish/functions")) if n.endswith(".fish")}
allowed = {
    "_recompile_zsh_files", "dot", "dot-secrets", "zsh-update", "zsh-update-check",
    "zsh-update-config", "zsh-update-plugins", "zsh-update-ssot", "zsh-update-system",
    # zsh-only profiling and compilation helpers (functions/performance.zsh)
    "_execute_deferred", "defer", "measure", "setup_autoload", "timer_start",
    "timer_stop", "zcompile_dir", "zcompile_if_needed", "zsh_benchmark",
}
missing = zsh - fish - allowed
assert not missing, sorted(missing)
print(len(zsh), "zsh functions covered")
PY
  run python3 "$py" "$repo"
  [ "$status" -eq 0 ]
  [[ "$output" == *"zsh functions covered"* ]]
}

@test "fish helper utilities behave (string, base64, urlencode)" {
  command -v fish >/dev/null || skip "fish is not installed"
  run fish -c 'lowercase HELLO'
  [ "$output" = hello ]
  run fish -c 'uppercase hello'
  [ "$output" = HELLO ]
  run fish -c 'strlen héllo'
  [ "$output" = 5 ]
  run fish -c 'urlencode "a b"'
  [ "$output" = 'a%20b' ]
  run fish -c 'echo abc | b64encode'
  [ "$output" = YWJj ]
  run fish -c 'echo YWJj | b64decode'
  [ "$output" = abc ]
}

@test "fish bitcoin toolkit is loaded with the dynamic prefix" {
  command -v fish >/dev/null || skip "fish is not installed"
  run env DOTFILES_DIR="$repo" DOTFILES_SECRETS_CACHE_DIR="$tmp/no-vault-cache" fish -ic 'type -q btc-help; and type -q btc-price; and type -q btc-halving; and echo BTC_OK'
  [ "$status" -eq 0 ]
  [[ "$output" == *BTC_OK* ]]
  run env DOTFILES_DIR="$repo" DOTFILES_SECRETS_CACHE_DIR="$tmp/no-vault-cache" BTC_PREFIX=mybtc fish -ic 'type -q mybtc-help; and echo PREFIX_OK'
  [ "$status" -eq 0 ]
  [[ "$output" == *PREFIX_OK* ]]
  run env DOTFILES_DIR="$repo" DOTFILES_SECRETS_CACHE_DIR="$tmp/no-vault-cache" BTC_PREFIX='bad;x' fish -ic 'type -q btc-help; and echo FALLBACK_OK'
  [ "$status" -eq 0 ]
  [[ "$output" == *FALLBACK_OK* ]]
}

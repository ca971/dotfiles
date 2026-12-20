#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/shells.bats
# @description Bats checks for secondary-shell syntax, startup and core hooks.
# @author      ca971
# @license     MIT
# @since       2026-12-20
# @see         docs/SHELLS.md, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "secondary shell contract is documented and has one Nushell source" {
  [ -f "$repo/docs/SHELLS.md" ]
  grep -Fq 'The 8/10 bar' "$repo/docs/SHELLS.md"
  grep -Fq 'docs/SHELLS.md' "$repo/README.md"
  [ ! -e "$repo/shells/nushell" ]
  grep -Eq '^fish = "' "$repo/.mise.toml"
  grep -Eq '^nushell = "' "$repo/.mise.toml"
}

@test "Fish configuration and compatibility files have valid syntax" {
  command -v fish >/dev/null || skip "fish is not installed"
  for file in \
    "$repo/home/dot_config/fish/config.fish" \
    "$repo/home/dot_config/fish/conf.d/00-mise-shims.fish" \
    "$repo/shells/fish/config.fish" \
    "$repo/compat/aliases.fish"; do
    run fish -n "$file"
    [ "$status" -eq 0 ]
  done
}

@test "Nushell configuration files parse cleanly" {
  command -v nu >/dev/null || skip "nushell is not installed"
  for file in \
    "$repo/home/dot_config/nushell/config.nu" \
    "$repo/home/dot_config/nushell/env.nu" \
    "$repo/home/dot_config/nushell/generated/path-candidates.nu"; do
    run nu --no-config-file --ide-check 100000 "$file"
    [ "$status" -eq 0 ]
  done
}

@test "Fish loads cleanly in an isolated HOME" {
  command -v fish >/dev/null || skip "fish is not installed"
  fish_bin=$(command -v fish)
  shell_path=$(python3 -c 'import os; print(":".join(p for p in os.environ["PATH"].split(":") if not p.rstrip("/").endswith("/mise/shims")))')
  run env PATH="$shell_path" TERM=xterm-256color DOTFILES_DIR="$repo" "$fish_bin" -ic '
    test -n "$XDG_CONFIG_HOME"; or exit 10
    test -d "$XDG_CONFIG_HOME"; or exit 10
    type -q dot; or exit 11
    type -q __dotfiles_path_rebuild; or exit 12
    test (count $PATH) -gt 0; or exit 13
    echo FISH_SMOKE_OK
  '
  [ "$status" -eq 0 ]
  [[ "$output" == *FISH_SMOKE_OK* ]]
  [[ "$output" != *Error* ]]
}

@test "Nushell loads cleanly in an isolated HOME" {
  command -v nu >/dev/null || skip "nushell is not installed"
  nu_bin=$(command -v nu)
  shell_path=$(python3 -c 'import os; print(":".join(p for p in os.environ["PATH"].split(":") if not p.rstrip("/").endswith("/mise/shims")))')
  run env PATH="$shell_path" TERM=xterm-256color DOTFILES_DIR="$repo" "$nu_bin" --login -c '
    if ($env.XDG_CONFIG_HOME | is-empty) or not ($env.XDG_CONFIG_HOME | path exists) { exit 10 }
    if (which ll | length) == 0 { exit 11 }
    if ($env.PATH | length) == 0 { exit 12 }
    print NU_SMOKE_OK
  '
  [ "$status" -eq 0 ]
  [[ "$output" == *NU_SMOKE_OK* ]]
  [[ "$output" != *Error* ]]
}

@test "Bash and Nushell load the restored fzf and Atuin hooks" {
  grep -Fq 'fzf --bash' "$repo/shells/bash/.bashrc"
  grep -Fq 'atuin init bash --disable-up-arrow' "$repo/shells/bash/.bashrc"
  grep -Fq 'source $atuin_path' "$repo/home/dot_config/nushell/config.nu"
  ! grep -Fq 'shells/nushell' "$repo/tests/cutover.bats"
}

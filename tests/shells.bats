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
  grep -Eq '^powershell = "' "$repo/.mise.toml"
}

@test "Fish and Nushell use generated native environments and portable aliases" {
  [ -s "$repo/shells/fish/generated/env.fish" ]
  [ -s "$repo/home/dot_config/nushell/generated/env.nu" ]
  [ -s "$repo/shells/bash/generated/aliases.bash" ]
  [ -s "$repo/shells/fish/generated/aliases.fish" ]
  grep -Fq 'generated/env.fish' "$repo/shells/fish/config.fish"
  grep -Fq 'source ./generated/env.nu' "$repo/home/dot_config/nushell/env.nu"
  ! grep -Fq 'shells/shared/env.generated.sh' "$repo/shells/fish/config.fish"
  ! grep -Fq 'shells/shared/env.generated.sh' "$repo/home/dot_config/nushell/env.nu"
  grep -Fq 'generated/aliases.bash' "$repo/shells/bash/.bashrc"
  grep -Fq 'generated/aliases.fish' "$repo/shells/fish/config.fish"
}

@test "Fish configuration and compatibility files have valid syntax" {
  command -v fish >/dev/null || skip "fish is not installed"
  for file in \
    "$repo/home/dot_config/fish/config.fish" \
    "$repo/home/dot_config/fish/conf.d/00-mise-shims.fish" \
    "$repo/shells/fish/config.fish" \
    "$repo/shells/fish/generated/aliases.fish"; do
    run fish -n "$file"
    [ "$status" -eq 0 ]
  done
}

@test "Nushell configuration files parse cleanly" {
  command -v nu >/dev/null || skip "nushell is not installed"
  nu_bin=$(command -v nu)
  shell_path=$(python3 -c 'import os; print(":".join(p for p in os.environ["PATH"].split(":") if not p.rstrip("/").endswith("/mise/shims")))')
  run env -u GPG_TTY PATH="$shell_path" TERM=xterm-256color DOTFILES_DIR="$repo" "$nu_bin" --login -c 'exit'
  [ "$status" -eq 0 ]
  for file in \
    "$repo/home/dot_config/nushell/config.nu" \
    "$repo/home/dot_config/nushell/env.nu" \
    "$repo/home/dot_config/nushell/generated/env.nu" \
    "$repo/home/dot_config/nushell/generated/aliases.nu" \
    "$repo/home/dot_config/nushell/generated/path-candidates.nu" \
    "$repo/home/dot_config/nushell/complex-aliases.nu" \
    "$repo/home/dot_config/nushell/helpers.nu" \
    "$repo/home/dot_config/nushell/helpers-docker.nu" \
    "$repo/home/dot_config/nushell/helpers-kubernetes.nu" \
    "$repo/home/dot_config/nushell/helpers-network.nu" \
    "$repo/home/dot_config/nushell/helpers-fileops.nu" \
    "$repo/home/dot_config/nushell/helpers-system.nu" \
    "$repo/home/dot_config/nushell/helpers-git.nu" \
    "$repo/home/dot_config/nushell/helpers-archive.nu" \
    "$repo/home/dot_config/nushell/helpers-navigation.nu" \
    "$repo/home/dot_config/nushell/helpers-poweruser.nu" \
    "$repo/home/dot_config/nushell/helpers-tmux.nu" \
    "$repo/home/dot_config/nushell/helpers-update.nu"; do
    run env PATH="$shell_path" "$nu_bin" --no-config-file --ide-check 100000 "$file"
    [ "$status" -eq 0 ]
    [[ "$output" != *'"severity":"Error"'* ]]
  done
}

@test "Fish loads cleanly in an isolated HOME" {
  command -v fish >/dev/null || skip "fish is not installed"
  fish_bin=$(command -v fish)
  shell_path=$(python3 -c 'import os; print(":".join(p for p in os.environ["PATH"].split(":") if not p.rstrip("/").endswith("/mise/shims")))')
  run env -u GPG_TTY PATH="$shell_path" TERM=xterm-256color DOTFILES_DIR="$repo" "$fish_bin" -ic '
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
  [ -f "$XDG_CACHE_HOME/dotfiles/fish/tool-inits.fish" ]
}

@test "Nushell loads cleanly in an isolated HOME" {
  command -v nu >/dev/null || skip "nushell is not installed"
  nu_bin=$(command -v nu)
  shell_path=$(python3 -c 'import os; print(":".join(p for p in os.environ["PATH"].split(":") if not p.rstrip("/").endswith("/mise/shims")))')
  run env -u GPG_TTY PATH="$shell_path" TERM=xterm-256color DOTFILES_DIR="$repo" "$nu_bin" --login -c '
    if ($env.XDG_CONFIG_HOME | is-empty) or not ($env.XDG_CONFIG_HOME | path exists) { exit 10 }
    if (which ll | length) == 0 { exit 11 }
    if ($env.PATH | length) == 0 { exit 12 }
    print NU_SMOKE_OK
  '
  [ "$status" -eq 0 ]
  [[ "$output" == *NU_SMOKE_OK* ]]
  [[ "$output" != *Error* ]]
  [ -f "$XDG_CACHE_HOME/nushell/dotfiles/tool-inits.nu" ]
}

@test "Bash and Nushell load the restored fzf and Atuin hooks" {
  grep -Fq 'fzf --bash' "$repo/shells/bash/.bashrc"
  grep -Fq 'atuin init bash --disable-up-arrow' "$repo/shells/bash/.bashrc"
  grep -Fq 'let __dotfiles_atuin = (which atuin' "$repo/home/dot_config/nushell/env.nu"
  grep -Fq 'tool-inits.nu' "$repo/home/dot_config/nushell/config.nu"
  ! grep -Fq 'shells/nushell' "$repo/tests/cutover.bats"
}

@test "Bash readline completion and history keys are configured" {
  grep -Fq 'set completion-ignore-case on' "$repo/home/dot_config/readline/inputrc"
  grep -Fq 'set show-all-if-ambiguous on' "$repo/home/dot_config/readline/inputrc"
  grep -Fq 'C-p": history-search-backward' "$repo/home/dot_config/readline/inputrc"
  grep -Fq 'e[A": history-search-backward' "$repo/home/dot_config/readline/inputrc"
}

@test "shell startup budget and p95 report are enforced" {
  command -v zsh >/dev/null || skip "zsh is not installed"
  command -v python3 >/dev/null || skip "python3 is not installed"

  run python3 "$repo/scripts/measure-shell-startup.py" --shells zsh --runs 1 --budget-ms 0.001 --strict
  [ "$status" -ne 0 ]
  [[ "$output" == *"p95:"* ]]
  [[ "$output" == *"startup budget exceeded"* ]]

  run python3 "$repo/scripts/measure-shell-startup.py" --shells zsh --runs 1 --budget-ms 100000 --no-baseline
  [ "$status" -eq 0 ]
  [[ "$output" == *"p95:"* ]]
  [[ "$output" == *"startup budgets: OK"* ]]
}

@test "interactive zsh starts cleanly in a pseudo-terminal" {
  command -v python3 >/dev/null 2>&1 || skip "python3 is not installed"
  command -v zsh >/dev/null 2>&1 || skip "zsh is not installed"
  # Hermetic zinit stub: the test HOME has no plugin checkout, and the real
  # generated plugins.zsh would otherwise clone it from GitHub.
  mkdir -p "$XDG_DATA_HOME/zinit/zinit.git"
  printf 'zinit() { :; }\n' >"$XDG_DATA_HOME/zinit/zinit.git/zinit.zsh"
  run env DOTFILES_DIR="$repo" DOTFILES_ZSH_SKIP_COMPINIT_AUDIT=1 python3 "$repo/scripts/smoke-interactive-zsh.py" --timeout 8
  [ "$status" -eq 0 ]
  [[ "$output" == *"interactive zsh smoke: OK"* ]]
}

@test "interactive zsh with TERM=dumb emits no Starship error" {
  command -v python3 >/dev/null 2>&1 || skip "python3 is not installed"
  command -v zsh >/dev/null 2>&1 || skip "zsh is not installed"
  mkdir -p "$XDG_DATA_HOME/zinit/zinit.git"
  printf 'zinit() { :; }\n' >"$XDG_DATA_HOME/zinit/zinit.git/zinit.zsh"
  run env DOTFILES_DIR="$repo" DOTFILES_ZSH_SKIP_COMPINIT_AUDIT=1 python3 "$repo/scripts/smoke-interactive-zsh.py" --timeout 8 --term dumb
  [ "$status" -eq 0 ]
  [[ "$output" == *"interactive zsh smoke: OK"* ]]
}

@test "WSL platform module exists, parses and is guarded" {
  file="$repo/home/dot_config/zsh/platform/wsl.zsh"
  [ -f "$file" ]
  run zsh -n "$file"
  [ "$status" -eq 0 ]
  grep -Fq '"$ZSH_PLATFORM" == "wsl"' "$file"
  grep -Fq 'ZSH_PLATFORM="wsl"' "$repo/home/dot_config/zsh/core/00-platform.zsh"
}

@test "fish exports SHELL as the fish binary so tmux panes use fish" {
  command -v fish >/dev/null || skip "fish is not installed"
  run env DOTFILES_DIR="$repo" fish -ic 'echo SHELL=$SHELL'
  [ "$status" -eq 0 ]
  [[ "$output" == *SHELL=*fish* ]]
}

@test "bash complex aliases are ported as functions" {
  file="$repo/shells/bash/complex-aliases.bash"
  [ -f "$file" ]
  grep -Fq 'complex-aliases.bash' "$repo/shells/bash/.bashrc"
  run bash -c 'source "$1"; for f in reload cdc cdz psg topmem topcpu usage uuid dirsize dev work lab infra dt lnk glg brewup ruby-fix aptup aptfull aptclean dnfclean; do type -t $f; done' _ "$file"
  [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | sort -u)" = function ]
}

@test "Nushell complex aliases and helper subset are wired" {
  command -v nu >/dev/null || skip "nushell is not installed"
  [ -f "$repo/home/dot_config/nushell/complex-aliases.nu" ]
  [ -f "$repo/home/dot_config/nushell/helpers.nu" ]
  grep -Fq 'complex-aliases.nu' "$repo/home/dot_config/nushell/config.nu"
  grep -Fq 'helpers.nu' "$repo/home/dot_config/nushell/config.nu"
  run env -u GPG_TTY nu -c "source '$repo/home/dot_config/nushell/helpers.nu'; lowercase HELLO"
  [ "$status" -eq 0 ]
  [ "$output" = hello ]
}

@test "Nushell extended helper library is wired" {
  for f in docker kubernetes network fileops system git archive navigation; do
    [ -f "$repo/home/dot_config/nushell/helpers-$f.nu" ] || return 1
    grep -Fq "source ./helpers-$f.nu" "$repo/home/dot_config/nushell/config.nu" || return 1
  done
}

@test "Nushell power-user and tmux helpers are wired" {
  for f in poweruser tmux; do
    [ -f "$repo/home/dot_config/nushell/helpers-$f.nu" ] || return 1
    grep -Fq "source ./helpers-$f.nu" "$repo/home/dot_config/nushell/config.nu" || return 1
  done
}

@test "Nushell last gaps: update orchestrator, hooks and ssh completion are wired" {
  [ -f "$repo/home/dot_config/nushell/helpers-update.nu" ]
  grep -Fq 'source ./helpers-update.nu' "$repo/home/dot_config/nushell/config.nu"
  grep -Fq 'command_not_found' "$repo/home/dot_config/nushell/config.nu"
  grep -Fq 'nu_sudo_prefix' "$repo/home/dot_config/nushell/config.nu"
  grep -Fq '__dotfiles_ssh_hosts_complete' "$repo/home/dot_config/nushell/helpers-tmux.nu"
}

@test "Fish tool-init cache refreshes when a tool shim is newer" {
  command -v fish >/dev/null || skip "fish is not installed"
  command -v starship >/dev/null || skip "starship is not installed"
  cache="$XDG_CACHE_HOME/dotfiles/fish/tool-inits.fish"
  run env DOTFILES_DIR="$repo" fish -ic 'echo ok'
  [ "$status" -eq 0 ]
  [ -f "$cache" ]
  marker="$tmp/tool-init-marker"
  : > "$marker"
  touch -t 200001010000 "$cache"
  ! [ "$cache" -nt "$marker" ]
  run env DOTFILES_DIR="$repo" fish -ic 'echo refreshed'
  [ "$status" -eq 0 ]
  [ "$cache" -nt "$marker" ]
}

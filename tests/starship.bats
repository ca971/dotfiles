#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/starship.bats
# @description Bats checks for the Starship theme invariants, shared resolver,
#              rendered shell labels and all-shell environment consistency.
# @author      ca971
# @license     MIT
# @since       2026-12-21
# @see         themes/starship-selector.sh, scripts/validate-starship.py
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "Starship themes satisfy module, privacy and timeout invariants" {
  run python3 "$repo/scripts/validate-starship.py"
  [ "$status" -eq 0 ]
  [[ "$output" == *"3 themes validated"* ]]
}

@test "Starship theme resolver respects context and validates overrides" {
  selector="$repo/themes/starship-selector.sh"

  run env -u DOTFILES_STARSHIP_THEME -u DOTFILES_STARSHIP_CONTEXT \
    DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh -c '. "$1"; printf "%s" "$STARSHIP_THEME"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "powerline" ]

  run env -u DOTFILES_STARSHIP_THEME DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=ssh \
    sh -c '. "$1"; printf "%s" "$STARSHIP_THEME"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "minimal" ]

  run env -u DOTFILES_STARSHIP_THEME DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=k8s \
    sh -c '. "$1"; printf "%s" "$STARSHIP_THEME"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "nerd" ]

  run env -u DOTFILES_STARSHIP_THEME -u DOTFILES_STARSHIP_CONTEXT \
    DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=k8s \
    DOTFILES_STARSHIP_THEME=minimal \
    sh -c '. "$1"; printf "%s|%s" "$STARSHIP_THEME" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "minimal|$repo/themes/starship-minimal.toml" ]

  run env -u DOTFILES_STARSHIP_THEME DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=ssh \
    sh "$selector" --print-theme
  [ "$status" -eq 0 ]
  [ "$output" = "minimal" ]

  run env -u DOTFILES_STARSHIP_THEME DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_THEME='../../untrusted' \
    sh -c '. "$1" 2>/dev/null; printf "%s" "$STARSHIP_THEME"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "powerline" ]
}

@test "Starship has one resolved theme source and no duplicate selectors" {
  [ -s "$repo/themes/starship-selector.sh" ]
  [ ! -e "$repo/home/themes/starship-selector.sh" ]
  [ ! -e "$repo/home/themes/starship-selector.zsh" ]
  [ ! -e "$HOME/themes/starship-selector.sh" ]
  [ ! -e "$HOME/themes/starship-selector.zsh" ]

  grep -Fq 'themes/starship-selector.sh' "$repo/shells/bash/.bashrc"
  grep -Fq 'themes/starship-selector.sh' "$repo/home/dot_config/zsh/dot_zshrc"
  grep -Fq 'themes/starship-selector.sh' "$repo/shells/fish/config.fish"
  grep -Fq 'themes/starship-selector.sh' "$repo/home/dot_config/nushell/env.nu"
  grep -Fq 'themes/starship-selector.sh' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"
  grep -Fq -- '--print-theme' "$repo/shells/fish/config.fish"
  grep -Fq -- '--print-theme' "$repo/home/dot_config/nushell/env.nu"
  grep -Fq -- '--print-theme' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"

  ! grep -Fq 'STARSHIP_CONFIG' "$repo/home/dot_config/zsh/generated/env.zsh"
  ! grep -Fq 'STARSHIP_CONFIG' "$repo/shells/fish/generated/env.fish"
  ! grep -Fq 'STARSHIP_CONFIG' "$repo/home/dot_config/nushell/generated/env.nu"
  ! grep -Fq 'STARSHIP_CONFIG' "$repo/home/dot_config/powershell/generated/env.ps1"
}

@test "Starship renders visible shell labels and a failure status for all themes" {
  command -v starship >/dev/null || skip "starship is not installed"

  python3 - "$repo" <<'PY'
import os
import re
import subprocess
import sys

repo = sys.argv[1]
ansi = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
labels = {"zsh": "zsh", "bash": "bash", "fish": "fish", "nu": "nu", "pwsh": "pwsh"}

for theme in ("powerline", "minimal", "nerd"):
    config = os.path.join(repo, "themes", f"starship-{theme}.toml")
    for shell, label in labels.items():
        env = os.environ.copy()
        env.update(
            STARSHIP_CONFIG=config,
            STARSHIP_SHELL=shell,
            TERM="xterm-256color",
            STARSHIP_LOG="error",
        )
        prompt = subprocess.run(
            ["starship", "prompt", "--status", "0", "--terminal-width", "200", "--path", "/"],
            env=env,
            text=True,
            capture_output=True,
            check=True,
        )
        output = ansi.sub("", prompt.stdout)
        assert label in output, f"{theme}/{shell}: shell label {label!r} missing"

        right = subprocess.run(
            [
                "starship",
                "prompt",
                "--right",
                "--status",
                "4242",
                "--terminal-width",
                "200",
                "--path",
                "/",
            ],
            env=env,
            text=True,
            capture_output=True,
            check=True,
        )
        assert "4242" in ansi.sub("", right.stdout), f"{theme}/{shell}: right status missing"
PY
}

@test "all supported shells resolve the same Starship theme variables" {
  for shell_bin in bash fish nu pwsh; do
    command -v "$shell_bin" >/dev/null || skip "$shell_bin is not installed"
  done

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=minimal \
    bash -ic 'printf "STARSHIP_SMOKE|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [[ "$output" == *"STARSHIP_SMOKE|minimal|$repo/themes/starship-minimal.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=minimal \
    zsh -fc 'source "$DOTFILES_DIR/themes/starship-selector.sh"; printf "STARSHIP_SMOKE|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [[ "$output" == *"STARSHIP_SMOKE|minimal|$repo/themes/starship-minimal.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=minimal \
    fish -ic 'printf "STARSHIP_SMOKE|%s|%s\n" $STARSHIP_THEME $STARSHIP_CONFIG'
  [[ "$output" == *"STARSHIP_SMOKE|minimal|$repo/themes/starship-minimal.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=minimal \
    nu --login -c 'print $"STARSHIP_SMOKE|($env.STARSHIP_THEME)|($env.STARSHIP_CONFIG)"'
  [[ "$output" == *"STARSHIP_SMOKE|minimal|$repo/themes/starship-minimal.toml"* ]]

  nu_bin=$(command -v nu)
  run env PATH="/usr/bin:/bin" DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=minimal \
    "$nu_bin" --login -c 'print $"STARSHIP_SMOKE|($env.STARSHIP_THEME)|($env.STARSHIP_CONFIG)"'
  [[ "$output" == *"STARSHIP_SMOKE|minimal|$repo/themes/starship-minimal.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=minimal \
    pwsh -NoLogo -Command 'Write-Output "STARSHIP_SMOKE|$env:STARSHIP_THEME|$env:STARSHIP_CONFIG"'
  [[ "$output" == *"STARSHIP_SMOKE|minimal|$repo/themes/starship-minimal.toml"* ]]
}

@test "Starship shows tmux and swaps to a magnifier only when zoomed" {
  mkdir -p "$tmp/bin"
  cat > "$tmp/bin/tmux" <<'STUB'
#!/bin/sh
printf '%s\n' "${FAKE_TMUX_ZOOM:-0}"
STUB
  chmod +x "$tmp/bin/tmux"

  run env -u TMUX -u TMUX_PANE "$repo/scripts/starship-tmux.sh"
  [ "$status" -eq 0 ]
  [ -z "$output" ]

  run env PATH="$tmp/bin:$PATH" TMUX=test TMUX_PANE=%1 FAKE_TMUX_ZOOM=0 \
    "$repo/scripts/starship-tmux.sh"
  [ "$status" -eq 0 ]
  [ "$output" = " tmux" ]

  run env PATH="$tmp/bin:$PATH" TMUX=test TMUX_PANE=%1 FAKE_TMUX_ZOOM=1 \
    "$repo/scripts/starship-tmux.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "󰍉 tmux" ]

  command -v starship >/dev/null || skip "starship is not installed"

  for theme in powerline minimal nerd; do
    run env PATH="$tmp/bin:$PATH" TMUX=test TMUX_PANE=%1 FAKE_TMUX_ZOOM=0 \
      DOTFILES_DIR="$repo" STARSHIP_CONFIG="$repo/themes/starship-$theme.toml" \
      STARSHIP_SHELL=zsh STARSHIP_LOG=error TERM=xterm-256color \
      starship prompt --status 0 --terminal-width 200 --path /
    [ "$status" -eq 0 ]
    [[ "$output" == *" tmux"* ]]
    [[ "$output" != *"󰍉"* ]]
    [[ "$output" != *".tmux"* ]]
    if [ "$theme" = powerline ]; then
      [[ "$output" != *"tmux "* ]]
    fi

    run env PATH="$tmp/bin:$PATH" TMUX=test TMUX_PANE=%1 FAKE_TMUX_ZOOM=1 \
      DOTFILES_DIR="$repo" STARSHIP_CONFIG="$repo/themes/starship-$theme.toml" \
      STARSHIP_SHELL=zsh STARSHIP_LOG=error TERM=xterm-256color \
      starship prompt --status 0 --terminal-width 200 --path /
    [ "$status" -eq 0 ]
    [[ "$output" == *"󰍉 tmux"* ]]
    [[ "$output" != *".tmux"* ]]
  done
}

@test "Starship powerline spaces git status and the Lua module" {
  command -v starship >/dev/null || skip "starship is not installed"
  work="$tmp/spacing"
  mkdir -p "$work"
  git -C "$work" init -q -b main
  printf 'return {}\n' > "$work/init.lua"
  git -C "$work" add init.lua

  run env -u TMUX -u TMUX_PANE DOTFILES_DIR="$repo" \
    STARSHIP_CONFIG="$repo/themes/starship-powerline.toml" STARSHIP_SHELL=zsh \
    STARSHIP_LOG=error TERM=xterm-256color \
    starship prompt --status 0 --terminal-width 200 --path "$work"
  [ "$status" -eq 0 ]
  [[ "$output" == *"main 󰐖"* ]]
  [[ "$output" == *"  v"* ]]
}

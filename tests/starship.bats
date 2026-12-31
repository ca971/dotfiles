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
  # Keep zsh startup hermetic: the isolated HOME must not clone zinit or fetch
  # snippets while testing the theme selector.
  mkdir -p "$XDG_DATA_HOME/zinit/zinit.git"
  printf 'zinit() { :; }\n' >"$XDG_DATA_HOME/zinit/zinit.git/zinit.zsh"
  # Selector tests run against the non-WSL variant names by default, even on
  # the real WSL CI runner; the WSL test unsets this to exercise detection.
  export DOTFILES_STARSHIP_WSL=0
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
  grep -Fq -- '--print-config' "$repo/shells/fish/config.fish"
  grep -Fq -- '--print-config' "$repo/home/dot_config/nushell/env.nu"
  grep -Fq -- '--print-config' "$repo/home/dot_config/powershell/Microsoft.PowerShell_profile.ps1"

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

  run env -u TMUX -u TMUX_PANE -u PWD DOTFILES_DIR="$repo" \
    STARSHIP_CONFIG="$repo/themes/starship-powerline.toml" STARSHIP_SHELL=zsh \
    STARSHIP_LOG=error TERM=xterm-256color \
    starship prompt --status 0 --terminal-width 200 --path "$work"
  [ "$status" -eq 0 ]
  [[ "$output" == *"main 󰐖"* ]]
  [[ "$output" == *"  v"* ]]
}

@test "Starship powerline palette and separator defaults keep the checked-in theme" {
  selector="$repo/themes/starship-selector.sh"

  run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR \
    DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh -c '. "$1"; printf "%s|%s" "$STARSHIP_THEME" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "powerline|$repo/themes/starship-powerline.toml" ]

  run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR \
    DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_PALETTE=catppuccin_mocha \
    DOTFILES_STARSHIP_SEPARATOR=slant \
    sh -c '. "$1"; printf "%s" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "$repo/themes/starship-powerline.toml" ]
  [ ! -e "$XDG_STATE_HOME/dotfiles/starship" ]

  run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR \
    DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh "$selector" --print-palette
  [ "$status" -eq 0 ]
  [ "$output" = "catppuccin_mocha" ]

  run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR \
    DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh "$selector" --print-separator
  [ "$status" -eq 0 ]
  [ "$output" = "slant" ]
}

@test "Starship powerline selects every allowlisted palette via rendered XDG state" {
  selector="$repo/themes/starship-selector.sh"

  for palette in catppuccin_macchiato catppuccin_frappe catppuccin_latte tokyonight \
    gruvbox_material nord rose_pine kanagawa everforest solarized_osaka \
    nvim_statusline; do
    run env -u DOTFILES_STARSHIP_SEPARATOR DOTFILES_DIR="$repo" \
      DOTFILES_STARSHIP_CONTEXT=workstation \
      DOTFILES_STARSHIP_PALETTE="$palette" \
      sh -c '. "$1"; printf "%s" "$STARSHIP_CONFIG"' _ "$selector"
    [ "$status" -eq 0 ]
    [ "$output" = "$XDG_STATE_HOME/dotfiles/starship/powerline-$palette-slant.toml" ]
    [ -f "$output" ]
    grep -Fxq "palette = \"$palette\"" "$output"
    grep -Fq "[palettes.$palette]" "$output"
  done

  run env -u DOTFILES_STARSHIP_SEPARATOR DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_PALETTE=tokyonight \
    sh -c '. "$1"; printf "%s" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  python3 - "$output" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    data = tomllib.load(handle)

assert data["palette"] == "tokyonight", data["palette"]
palette = data["palettes"]["tokyonight"]
expected = {
    "base": "#1a1b26",
    "surface0": "#292e42",
    "blue": "#7aa2f7",
    "mauve": "#bb9af7",
    "peach": "#ff9e64",
    "green": "#9ece6a",
    "teal": "#73daca",
    "red": "#f7768e",
    "lavender": "#9d7cd8",
    "subtext1": "#a9b1d6",
}
for key, value in expected.items():
    assert palette[key] == value, (key, palette[key], value)
assert len(palette) == 26, len(palette)
PY

  grep -Fxq 'palette = "catppuccin_mocha"' "$repo/themes/starship-powerline.toml"
}

@test "Starship palette and separator choices persist across terminals" {
  selector="$repo/themes/starship-selector.sh"
  run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=workstation sh "$selector" --set-palette nvim_statusline
  [ "$status" -eq 0 ]
  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation sh "$selector" --set-separator round
  [ "$status" -eq 0 ]
  [ -f "$XDG_CONFIG_HOME/dotfiles/starship-theme.conf" ]
  grep -Fxq 'palette=nvim_statusline' "$XDG_CONFIG_HOME/dotfiles/starship-theme.conf"
  grep -Fxq 'separator=round' "$XDG_CONFIG_HOME/dotfiles/starship-theme.conf"
  run env -u DOTFILES_STARSHIP_PALETTE DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh "$selector" --print-palette
  [ "$status" -eq 0 ]
  [ "$output" = "nvim_statusline" ]
  run env -u DOTFILES_STARSHIP_SEPARATOR DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh "$selector" --print-separator
  [ "$status" -eq 0 ]
  [ "$output" = "round" ]
  run env DOTFILES_STARSHIP_PALETTE=nord DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    sh "$selector" --print-palette
  [ "$status" -eq 0 ]
  [ "$output" = "nord" ]
  run sh "$selector" --set-palette does-not-exist
  [ "$status" -ne 0 ]
  grep -Fxq 'palette=nvim_statusline' "$XDG_CONFIG_HOME/dotfiles/starship-theme.conf"
}

@test "Starship powerline palettes only change colours, never the configuration" {
  command -v starship >/dev/null || skip "starship is not installed"
  selector="$repo/themes/starship-selector.sh"

  run python3 - "$repo" "$selector" <<'PY'
import os
import re
import subprocess
import sys
import tempfile
import tomllib

repo, selector = sys.argv[1], sys.argv[2]
with open(os.path.join(repo, "themes", "starship-powerline.toml"), "rb") as handle:
    theme = tomllib.load(handle)
palettes = theme["palettes"]
assert len(palettes) == 12, len(palettes)


def rgb(value):
    return tuple(int(value[index : index + 2], 16) for index in (1, 3, 5))


def parse(text):
    text = text.replace("%{", "").replace("%}", "")
    parts = re.split(r"(\x1b\[[0-9;]*m)", text)
    fg = bg = None
    chars = []
    for part in parts:
        if part.startswith("\x1b["):
            codes = [int(code) if code else 0 for code in part[2:-1].split(";")]
            index = 0
            while index < len(codes):
                code = codes[index]
                if code == 0:
                    fg = bg = None
                elif code == 38 and index + 4 < len(codes):
                    fg = tuple(codes[index + 2 : index + 5])
                    index += 4
                elif code == 48 and index + 4 < len(codes):
                    bg = tuple(codes[index + 2 : index + 5])
                    index += 4
                index += 1
        else:
            for char in part:
                chars.append((char, fg, bg))
    visible = "".join(char for char, _, _ in chars)
    return visible, chars


baseline = None
for name, palette in palettes.items():
    state = tempfile.mkdtemp()
    env = dict(
        os.environ,
        XDG_STATE_HOME=state,
        DOTFILES_DIR=repo,
        DOTFILES_STARSHIP_CONTEXT="workstation",
        DOTFILES_STARSHIP_PALETTE=name,
        TERM="xterm-256color",
    )
    env.pop("DOTFILES_STARSHIP_SEPARATOR", None)
    env.pop("TMUX", None)
    env.pop("STARSHIP_CONFIG", None)
    config = subprocess.run(
        ["sh", selector, "--print-config"],
        env=env, capture_output=True, text=True, check=True,
    ).stdout.strip()
    rendered = subprocess.run(
        ["starship", "prompt"],
        cwd=tempfile.gettempdir(),
        env=dict(env, STARSHIP_CONFIG=config),
        capture_output=True, text=True, check=True,
    ).stdout
    visible, chars = parse(rendered)
    if baseline is None:
        baseline = visible
    assert visible == baseline, (name, visible, baseline)
    allowed = {rgb(palette[key]) for key in ("blue", "lavender", "green", "peach")}
    backgrounds = {bg for char, _, bg in chars if bg is not None}
    assert backgrounds <= allowed, (name, backgrounds, allowed)
    assert rgb(palette["green"]) in backgrounds, (name, "directory green missing")
    cap = [index for index, (char, _, _) in enumerate(chars) if char == "\ue0b4"]
    assert cap, name
    before = chars[cap[-1] - 1]
    cap_fg = chars[cap[-1]][1]
    assert cap_fg == before[2], (name, cap_fg, before[2])
PY
  [ "$status" -eq 0 ]
}

@test "Starship powerline separator variants render and use their glyphs" {
  command -v starship >/dev/null || skip "starship is not installed"
  selector="$repo/themes/starship-selector.sh"

  for separator in powerline round; do
    run env -u DOTFILES_STARSHIP_PALETTE DOTFILES_DIR="$repo" \
      DOTFILES_STARSHIP_CONTEXT=workstation \
      DOTFILES_STARSHIP_SEPARATOR="$separator" \
      sh -c '. "$1"; printf "%s" "$STARSHIP_CONFIG"' _ "$selector"
    [ "$status" -eq 0 ]
    config="$output"
    [ -f "$config" ]
    case "$separator" in
      powerline)
        grep -Fq '' "$config"
        ! grep -Fq '' "$config"
        ;;
      round)
        grep -Fq '' "$config"
        ! grep -Fq '' "$config"
        ;;
    esac

    run env -u TMUX -u TMUX_PANE STARSHIP_CONFIG="$config" STARSHIP_SHELL=zsh \
      STARSHIP_LOG=error TERM=xterm-256color \
      starship prompt --status 0 --terminal-width 200 --path /
    [ "$status" -eq 0 ]
    case "$separator" in
      powerline)
        [[ "$output" == *""* ]]
        [[ "$output" != *""* ]]
        ;;
      round)
        [[ "$output" == *""* ]]
        [[ "$output" != *""* ]]
        ;;
    esac
  done
}

@test "Starship powerline invalid palette and separator fall back with a warning" {
  selector="$repo/themes/starship-selector.sh"

  run env -u DOTFILES_STARSHIP_SEPARATOR DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_PALETTE='../../untrusted' \
    sh -c '. "$1"; printf "CONFIG=%s" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ignoring invalid DOTFILES_STARSHIP_PALETTE=../../untrusted"* ]]
  [[ "$output" == *"CONFIG=$repo/themes/starship-powerline.toml"* ]]

  run env -u DOTFILES_STARSHIP_PALETTE DOTFILES_DIR="$repo" \
    DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_SEPARATOR=curvy \
    sh -c '. "$1"; printf "CONFIG=%s" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ignoring invalid DOTFILES_STARSHIP_SEPARATOR=curvy"* ]]
  [[ "$output" == *"CONFIG=$repo/themes/starship-powerline.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_PALETTE=bogus DOTFILES_STARSHIP_SEPARATOR=round \
    sh -c '. "$1"; printf "CONFIG=%s" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [[ "$output" == *"ignoring invalid DOTFILES_STARSHIP_PALETTE=bogus"* ]]
  [[ "$output" == *"CONFIG=$XDG_STATE_HOME/dotfiles/starship/powerline-catppuccin_mocha-round.toml"* ]]
  [ -f "$XDG_STATE_HOME/dotfiles/starship/powerline-catppuccin_mocha-round.toml" ]
}

@test "Starship palette and separator options never affect the minimal theme" {
  selector="$repo/themes/starship-selector.sh"

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=ssh \
    DOTFILES_STARSHIP_PALETTE=tokyonight DOTFILES_STARSHIP_SEPARATOR=round \
    sh -c '. "$1"; printf "%s|%s" "$STARSHIP_THEME" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "minimal|$repo/themes/starship-minimal.toml" ]
  [ ! -e "$XDG_STATE_HOME/dotfiles/starship" ]
}

@test "Starship selector renders without DOTFILES_DIR and never writes to the repo" {
  mkdir -p "$HOME/dev/src/github.com/ca971"
  ln -s "$repo" "$HOME/dev/src/github.com/ca971/dotfiles"
  selector="$HOME/dev/src/github.com/ca971/dotfiles/themes/starship-selector.sh"
  before=$(cksum "$repo/themes/starship-powerline.toml")

  run env -u DOTFILES_DIR DOTFILES_STARSHIP_CONTEXT=workstation \
    DOTFILES_STARSHIP_PALETTE=tokyonight \
    sh -c '. "$1"; printf "%s|%s" "$STARSHIP_THEME" "$STARSHIP_CONFIG"' _ "$selector"
  [ "$status" -eq 0 ]
  [ "$output" = "powerline|$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-slant.toml" ]
  [ -f "$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-slant.toml" ]
  [ "$before" = "$(cksum "$repo/themes/starship-powerline.toml")" ]
}

@test "all supported shells resolve a rendered powerline palette variant" {
  for shell_bin in bash fish nu pwsh; do
    command -v "$shell_bin" >/dev/null || skip "$shell_bin is not installed"
  done

  variant="$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-round.toml"
  export DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation
  export DOTFILES_STARSHIP_PALETTE=tokyonight DOTFILES_STARSHIP_SEPARATOR=round

  run bash -ic 'printf "STARSHIP_SMOKE|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [[ "$output" == *"STARSHIP_SMOKE|powerline|$variant"* ]]

  run zsh -fc 'source "$DOTFILES_DIR/themes/starship-selector.sh"; printf "STARSHIP_SMOKE|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [[ "$output" == *"STARSHIP_SMOKE|powerline|$variant"* ]]

  run fish -ic 'printf "STARSHIP_SMOKE|%s|%s\n" $STARSHIP_THEME $STARSHIP_CONFIG'
  [[ "$output" == *"STARSHIP_SMOKE|powerline|$variant"* ]]

  run nu --login -c 'print $"STARSHIP_SMOKE|($env.STARSHIP_THEME)|($env.STARSHIP_CONFIG)"'
  [[ "$output" == *"STARSHIP_SMOKE|powerline|$variant"* ]]

  run pwsh -NoLogo -Command 'Write-Output "STARSHIP_SMOKE|$env:STARSHIP_THEME|$env:STARSHIP_CONFIG"'
  [[ "$output" == *"STARSHIP_SMOKE|powerline|$variant"* ]]
}

@test "dot theme powerline honours palette and separator choices" {
  command -v zsh >/dev/null || skip "zsh is not installed"
  run env DOTFILES_DIR="$repo" TERM=xterm-256color zsh -ic \
    'dot theme powerline tokyonight round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-round.toml"* ]]

  run env DOTFILES_DIR="$repo" TERM=xterm-256color zsh -ic \
    'dot theme powerline >/dev/null 2>&1; dot theme palette tokyonight >/dev/null 2>&1; dot theme separator round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-round.toml"* ]]
}

@test "fish dot theme palette and separator update STARSHIP_CONFIG" {
  command -v fish >/dev/null || skip "fish is not installed"
  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation TERM=xterm-256color fish -ic \
    'dot theme powerline tokyonight round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-round.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation TERM=xterm-256color fish -ic \
    'dot theme palette tokyonight >/dev/null 2>&1; dot theme separator round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/powerline-tokyonight-round.toml"* ]]
}

@test "Starship powerline modules start with a space after their separator" {
  command -v starship >/dev/null || skip "starship is not installed"
  work="$tmp/spacing-lead"
  mkdir -p "$work"
  git -C "$work" init -q -b main
  printf '{"name":"x"}\n' > "$work/package.json"

  run env -u TMUX -u TMUX_PANE DOTFILES_DIR="$repo" \
    STARSHIP_CONFIG="$repo/themes/starship-powerline.toml" STARSHIP_SHELL=zsh \
    STARSHIP_LOG=error TERM=xterm-256color \
    starship prompt --status 0 --terminal-width 200 --path "$work"
  [ "$status" -eq 0 ]
  [[ "$output" == *" zsh"* ]]
  [[ "$output" == *"  main"* ]]
  [[ "$output" == *"  v"* ]]
  plain=$(printf '%s' "$output" | sed -E 's/%\{[^}]*%\}//g; s/\x1b\[[0-9;]*m//g')
  [[ "$plain" == *" …/"* ]]

  cd "$work"
  run env -u TMUX -u TMUX_PANE DOTFILES_DIR="$repo" \
    STARSHIP_CONFIG="$repo/themes/starship-powerline.toml" STARSHIP_SHELL=zsh \
    STARSHIP_LOG=error TERM=xterm-256color \
    starship prompt --status 0 --terminal-width 200
  [ "$status" -eq 0 ]
  plain=$(printf '%s' "$output" | sed -E 's/%\{[^}]*%\}//g; s/\x1b\[[0-9;]*m//g')
  [[ "$plain" == *" …/"* ]]
}

@test "Starship powerline conditional blocks leave no orphan separators" {
  command -v starship >/dev/null || skip "starship is not installed"
  work="$tmp/no-optional"
  mkdir -p "$work"

  run env -u TMUX -u TMUX_PANE DOTFILES_DIR="$repo" \
    STARSHIP_CONFIG="$repo/themes/starship-powerline.toml" STARSHIP_SHELL=zsh \
    STARSHIP_LOG=error TERM=xterm-256color \
    starship prompt --status 0 --terminal-width 200 --path "$work"
  [ "$status" -eq 0 ]
  plain=$(printf '%s' "$output" | sed -E 's/%\{[^}]*%\}//g; s/\x1b\[[0-9;]*m//g')
  [[ "$plain" != *""* ]]
  [[ "$plain" != *""* ]]
  [[ "$plain" == *" zsh "* ]]
}

@test "Starship powerline separates the directory from the git and tool blocks" {
  command -v starship >/dev/null || skip "starship is not installed"
  work="$tmp/spacing-separators"
  mkdir -p "$work"
  git -C "$work" init -q -b main
  printf '{"name":"x"}\n' > "$work/package.json"

  run env -u TMUX -u TMUX_PANE DOTFILES_DIR="$repo" \
    STARSHIP_CONFIG="$repo/themes/starship-powerline.toml" STARSHIP_SHELL=zsh \
    STARSHIP_LOG=error TERM=xterm-256color \
    starship prompt --status 0 --terminal-width 200 --path "$work"
  [ "$status" -eq 0 ]
  plain=$(printf '%s' "$output" | sed -E 's/%\{[^}]*%\}//g; s/\x1b\[[0-9;]*m//g')
  [[ "$plain" == *"  main"* ]]
  [[ "$plain" == *"  v"* ]]
}

@test "Starship os logo follows the platform the prompt runs on" {
  command -v starship >/dev/null || skip "starship is not installed"

  run python3 - "$repo" <<'PY'
import os
import platform
import re
import subprocess
import sys

repo = sys.argv[1]
system = platform.system()
distros = {
    "alpine": 0xF300,
    "arch": 0xF303,
    "centos": 0xF304,
    "debian": 0xF306,
    "elementary": 0xF309,
    "endeavouros": 0xF322,
    "fedora": 0xF30A,
    "gentoo": 0xF30D,
    "kali": 0xF327,
    "kde-neon": 0xF331,
    "linuxmint": 0xF08ED,
    "manjaro": 0xF312,
    "nixos": 0xF313,
    "nobara": 0xF380,
    "opensuse": 0xF314,
    "opensuse-leap": 0xF314,
    "opensuse-tumbleweed": 0xF314,
    "pop": 0xF32A,
    "raspbian": 0xF315,
    "rocky": 0xF32B,
    "solus": 0xF32D,
    "sles": 0xEF6D,
    "ubuntu": 0xF31B,
    "void": 0xF32E,
    "zorin": 0xF32F,
}
if system == "Darwin":
    expected = 0xF179  # Macos, Apple logo
elif system == "Windows":
    expected = 0xF17A  # Windows logo
elif system == "FreeBSD":
    expected = 0xF28F  # FreeBSD logo
elif system == "OpenBSD":
    expected = 0xF328  # OpenBSD logo
elif system == "NetBSD":
    expected = 0xF024  # NetBSD flag
elif system == "Linux":
    distro_id = ""
    try:
        with open("/etc/os-release", encoding="utf-8") as handle:
            for line in handle:
                if line.startswith("ID="):
                    distro_id = line.split("=", 1)[1].strip().strip('"').lower()
                    break
    except OSError:
        pass
    expected = distros.get(distro_id)
else:
    expected = None

if expected is not None:
    ansi = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
    for theme in ("powerline", "nerd"):
        env = os.environ.copy()
        env.update(
            STARSHIP_CONFIG=os.path.join(repo, "themes", f"starship-{theme}.toml"),
            STARSHIP_SHELL="zsh",
            STARSHIP_LOG="error",
            TERM="xterm-256color",
        )
        env.pop("TMUX", None)
        env.pop("TMUX_PANE", None)
        prompt = subprocess.run(
            ["starship", "prompt", "--status", "0", "--terminal-width", "200", "--path", "/"],
            env=env, text=True, capture_output=True, check=True,
        ).stdout
        visible = ansi.sub("", prompt)
        assert chr(expected) in visible, (theme, system, hex(expected), visible[:160])
PY
  [ "$status" -eq 0 ]
}

@test "Starship nvim_statusline shell block uses the peach background in powerline and nerd" {
  command -v starship >/dev/null || skip "starship is not installed"

  run python3 - "$repo" <<'PY'
import os
import re
import subprocess
import sys
import tempfile
import tomllib

repo = sys.argv[1]
for theme_name in ("powerline", "nerd"):
    with open(os.path.join(repo, "themes", f"starship-{theme_name}.toml"), "rb") as handle:
        theme = tomllib.load(handle)
    palette = theme["palettes"]["nvim_statusline"]
    assert palette["peach"] == "#BCC6E2", (theme_name, palette["peach"])
    assert palette["lavender"] == "#fab387", (theme_name, palette["lavender"])
    assert theme["shell"]["style"].startswith("bg:lavender fg:base"), theme["shell"]["style"]

    output = tempfile.mktemp(suffix=".toml")
    subprocess.run(
        ["sh", os.path.join(repo, "themes", "starship-render.sh"),
         "--theme", theme_name, "--palette", "nvim_statusline",
         "--separator", "round", "--output", output],
        check=True, capture_output=True,
    )
    env = os.environ.copy()
    env.update(
        STARSHIP_CONFIG=output,
        STARSHIP_SHELL="zsh",
        STARSHIP_LOG="error",
        TERM="xterm-256color",
    )
    env.pop("TMUX", None)
    env.pop("TMUX_PANE", None)
    prompt = subprocess.run(
        ["starship", "prompt", "--status", "0", "--terminal-width", "200", "--path", "/"],
        env=env, text=True, capture_output=True, check=True,
    ).stdout.replace("%{", "").replace("%}", "")
    parts = re.split(r"(\x1b\[[0-9;]*m)", prompt)
    fg = bg = None
    shell_bgs = set()
    for part in parts:
        if part.startswith("\x1b["):
            codes = [int(code) if code else 0 for code in part[2:-1].split(";")]
            index = 0
            while index < len(codes):
                code = codes[index]
                if code == 0:
                    fg = bg = None
                elif code == 38 and index + 4 < len(codes):
                    fg = tuple(codes[index + 2 : index + 5])
                    index += 4
                elif code == 48 and index + 4 < len(codes):
                    bg = tuple(codes[index + 2 : index + 5])
                    index += 4
                index += 1
        elif "zsh" in part:
            shell_bgs.add(bg)
    peach = (250, 179, 135)
    assert shell_bgs == {peach}, (theme_name, shell_bgs, peach)
PY
  [ "$status" -eq 0 ]
}

@test "Starship nerd theme renders palette and separator variants through the selector" {
  selector="$repo/themes/starship-selector.sh"

  for palette in catppuccin_mocha tokyonight nvim_statusline; do
    for separator in slant round; do
      run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR \
        DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=k8s \
        DOTFILES_STARSHIP_THEME=nerd \
        DOTFILES_STARSHIP_PALETTE="$palette" DOTFILES_STARSHIP_SEPARATOR="$separator" \
        sh -c '. "$1"; printf "%s" "$STARSHIP_CONFIG"' _ "$selector"
      [ "$status" -eq 0 ]
      if [ "$palette" = catppuccin_mocha ] && [ "$separator" = slant ]; then
        [ "$output" = "$repo/themes/starship-nerd.toml" ]
      else
        [ "$output" = "$XDG_STATE_HOME/dotfiles/starship/nerd-$palette-$separator.toml" ]
        [ -f "$output" ]
        grep -Fxq "palette = \"$palette\"" "$output"
        if [ "$separator" = round ]; then
          grep -Fq '' "$output"
          ! grep -Fq '' "$output"
        fi
      fi
    done
  done
}

@test "Starship nerd theme palettes only change colours" {
  command -v starship >/dev/null || skip "starship is not installed"

  run python3 - "$repo" <<'PY'
import os
import re
import subprocess
import sys
import tempfile
import tomllib

repo = sys.argv[1]
with open(os.path.join(repo, "themes", "starship-nerd.toml"), "rb") as handle:
    theme = tomllib.load(handle)


def rgb(value):
    return tuple(int(value[index : index + 2], 16) for index in (1, 3, 5))


def render(palette):
    out = tempfile.mktemp(suffix=".toml")
    subprocess.run(
        ["sh", os.path.join(repo, "themes", "starship-render.sh"),
         "--theme", "nerd", "--palette", palette, "--separator", "round",
         "--output", out],
        check=True, capture_output=True,
    )
    env = dict(os.environ, STARSHIP_CONFIG=out, STARSHIP_SHELL="zsh",
               STARSHIP_LOG="error", TERM="xterm-256color")
    env.pop("TMUX", None)
    env.pop("TMUX_PANE", None)
    return subprocess.run(
        ["starship", "prompt", "--status", "0", "--terminal-width", "220", "--path", "/"],
        env=env, text=True, capture_output=True, check=True,
    ).stdout


def parse(text):
    text = text.replace("%{", "").replace("%}", "")
    parts = re.split(r"(\x1b\[[0-9;]*m)", text)
    fg = bg = None
    chars = []
    for part in parts:
        if part.startswith("\x1b["):
            codes = [int(code) if code else 0 for code in part[2:-1].split(";")]
            index = 0
            while index < len(codes):
                code = codes[index]
                if code == 0:
                    fg = bg = None
                elif code == 38 and index + 4 < len(codes):
                    fg = tuple(codes[index + 2 : index + 5])
                    index += 4
                elif code == 48 and index + 4 < len(codes):
                    bg = tuple(codes[index + 2 : index + 5])
                    index += 4
                index += 1
        else:
            for char in part:
                chars.append((char, fg, bg))
    return "".join(char for char, _, _ in chars), chars


baseline = None
for palette_name in ("catppuccin_mocha", "tokyonight", "nvim_statusline"):
    visible, chars = parse(render(palette_name))
    # memory_usage always shows (threshold 0) and its percentage can change
    # between two renders; normalise it before comparing the visible text.
    normalised = re.sub(r"\d+%", "N%", visible)
    if baseline is None:
        baseline = normalised
    assert normalised == baseline, (palette_name, visible, baseline)
    palette = theme["palettes"][palette_name]
    backgrounds = {bg for _, _, bg in chars if bg is not None}
    allowed = {rgb(palette[key]) for key in ("blue", "lavender", "green", "peach")}
    assert backgrounds <= allowed, (palette_name, backgrounds, allowed)
    assert rgb(palette["lavender"]) in backgrounds, (palette_name, "shell block missing")
    assert rgb(palette["green"]) in backgrounds, (palette_name, "directory block missing")
PY
  [ "$status" -eq 0 ]
}

@test "Starship WSL variants show the Windows logo through custom.os" {
  command -v starship >/dev/null || skip "starship is not installed"
  selector="$repo/themes/starship-selector.sh"

  for theme_name in powerline nerd; do
    run env -u DOTFILES_STARSHIP_PALETTE -u DOTFILES_STARSHIP_SEPARATOR \
      -u DOTFILES_STARSHIP_WSL \
      DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation \
      DOTFILES_STARSHIP_THEME="$theme_name" \
      DOTFILES_STARSHIP_PALETTE=nvim_statusline DOTFILES_STARSHIP_SEPARATOR=round \
      WSL_DISTRO_NAME=Ubuntu \
      sh -c '. "$1"; printf "%s" "$STARSHIP_CONFIG"' _ "$selector"
    [ "$status" -eq 0 ]
    [ "$output" = "$XDG_STATE_HOME/dotfiles/starship/$theme_name-nvim_statusline-round-wsl.toml" ]
    [ -f "$output" ]

    run python3 - "$output" "$theme_name" <<'PY'
import os
import re
import subprocess
import sys
import tomllib

config, theme_name = sys.argv[1], sys.argv[2]
with open(config, "rb") as handle:
    data = tomllib.load(handle)
assert data["os"]["disabled"] is True, (theme_name, "built-in os still enabled")
assert data["custom"]["os"]["when"] is True, (theme_name, "custom.os missing")
assert "$custom" in data["format"], (theme_name, "$custom missing")
assert chr(0xF17A) in data["custom"]["os"]["symbol"], (theme_name, "windows glyph missing")

env = dict(os.environ, STARSHIP_CONFIG=config, STARSHIP_SHELL="zsh",
           STARSHIP_LOG="error", TERM="xterm-256color")
env.pop("TMUX", None)
env.pop("TMUX_PANE", None)
prompt = subprocess.run(
    ["starship", "prompt", "--status", "0", "--terminal-width", "220", "--path", "/"],
    env=env, text=True, capture_output=True, check=True,
).stdout
visible = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", prompt)
assert chr(0xF17A) in visible, (theme_name, "windows logo not rendered")
assert chr(0xF179) not in visible, (theme_name, "apple logo still rendered")
PY
    [ "$status" -eq 0 ]
  done
}

@test "Starship nerd theme uses safe shell icons and hides placeholder package versions" {
  command -v starship >/dev/null || skip "starship is not installed"

  run python3 - "$repo" <<'PY'
import os
import re
import subprocess
import sys
import tomllib

repo = sys.argv[1]
with open(os.path.join(repo, "themes", "starship-nerd.toml"), "rb") as handle:
    theme = tomllib.load(handle)
assert "$package" not in theme["format"]
assert "package" not in theme, "package module must be removed"
expected = {
    "zsh_indicator": 0xF018D,
    "bash_indicator": 0xF1183,
    "fish_indicator": 0xF023A,
    "nu_indicator": 0xE795,
    "powershell_indicator": 0xF0A0A,
}
for key, codepoint in expected.items():
    assert chr(codepoint) in theme["shell"][key], (key, theme["shell"][key])
for key, value in theme["shell"].items():
    if key.endswith("_indicator"):
        for char in value:
            if 0xE000 <= ord(char) <= 0xF8FF or 0xF0000 <= ord(char) <= 0xFFFFD:
                assert ord(char) in set(expected.values()), (key, hex(ord(char)))
env = dict(os.environ,
           STARSHIP_CONFIG=os.path.join(repo, "themes", "starship-nerd.toml"),
           STARSHIP_SHELL="zsh", STARSHIP_LOG="error", TERM="xterm-256color")
env.pop("TMUX", None)
env.pop("TMUX_PANE", None)
prompt = subprocess.run(
    ["starship", "prompt", "--status", "0", "--terminal-width", "220", "--path", repo],
    env=env, text=True, capture_output=True, check=True,
).stdout
visible = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", prompt)
assert "v0.0.0" not in visible, visible[:200]
assert chr(0xF0C30) not in visible, "old alpha_x_box glyph still rendered"
assert chr(0xF018D) in visible, "zsh icon missing"
PY
  [ "$status" -eq 0 ]
}

@test "Starship nerd audit scorecard reaches 9.5/10" {
  run python3 - "$repo" <<'PY'
import re
import sys
from pathlib import Path

text = Path(sys.argv[1], "docs", "STARSHIP-NERD-AUDIT.md").read_text()
rows = re.findall(
    r"^\|\s*([^|*][^|]*?)\s*\|\s*(\d+)\s*\|\s*(\d+(?:\.\d+)?)\s*\|", text, re.M
)
assert rows, "no scorecard rows found"
total_weight = sum(int(weight) for _, weight, _ in rows)
weighted = sum(int(weight) * float(score) for _, weight, score in rows) / total_weight
assert total_weight == 100, total_weight
assert weighted >= 9.5, weighted
PY
  [ "$status" -eq 0 ]
}

@test "dot theme nerd honours palette and separator choices" {
  command -v zsh >/dev/null || skip "zsh is not installed"
  run env DOTFILES_DIR="$repo" TERM=xterm-256color zsh -ic \
    'dot theme nerd tokyonight round >/dev/null 2>&1; printf "CFG|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|nerd|$XDG_STATE_HOME/dotfiles/starship/nerd-tokyonight-round.toml"* ]]

  run env DOTFILES_DIR="$repo" TERM=xterm-256color zsh -ic \
    'dot theme nerd >/dev/null 2>&1; dot theme palette nvim_statusline >/dev/null 2>&1; dot theme separator round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/nerd-nvim_statusline-round.toml"* ]]
}

@test "bash and fish dot theme nerd honour palette and separator choices" {
  command -v bash >/dev/null || skip "bash is not installed"
  run env DOTFILES_DIR="$repo" TERM=xterm-256color bash -ic \
    'dot theme nerd tokyonight round >/dev/null 2>&1; printf "CFG|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|nerd|$XDG_STATE_HOME/dotfiles/starship/nerd-tokyonight-round.toml"* ]]

  run env DOTFILES_DIR="$repo" TERM=xterm-256color bash -ic \
    'dot theme nerd >/dev/null 2>&1; dot theme palette nvim_statusline >/dev/null 2>&1; dot theme separator round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/nerd-nvim_statusline-round.toml"* ]]

  command -v fish >/dev/null || skip "fish is not installed"
  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation TERM=xterm-256color fish -ic \
    'dot theme nerd tokyonight round >/dev/null 2>&1; printf "CFG|%s|%s\n" "$STARSHIP_THEME" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|nerd|$XDG_STATE_HOME/dotfiles/starship/nerd-tokyonight-round.toml"* ]]

  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_CONTEXT=workstation TERM=xterm-256color fish -ic \
    'dot theme nerd >/dev/null 2>&1; dot theme palette nvim_statusline >/dev/null 2>&1; dot theme separator round >/dev/null 2>&1; printf "CFG|%s\n" "$STARSHIP_CONFIG"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/nerd-nvim_statusline-round.toml"* ]]
}

@test "nushell dot theme nerd honours palette and separator choices" {
  command -v nu >/dev/null || skip "nu is not installed"
  run env DOTFILES_DIR="$repo" TERM=xterm-256color nu --login -c \
    'dot theme nerd tokyonight round | ignore; print $"CFG|($env.STARSHIP_THEME)|($env.STARSHIP_CONFIG)"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|nerd|$XDG_STATE_HOME/dotfiles/starship/nerd-tokyonight-round.toml"* ]]

  run env DOTFILES_DIR="$repo" TERM=xterm-256color nu --login -c \
    'dot theme nerd | ignore; dot theme palette nvim_statusline | ignore; dot theme separator round | ignore; print $"CFG|($env.STARSHIP_CONFIG)"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"CFG|$XDG_STATE_HOME/dotfiles/starship/nerd-nvim_statusline-round.toml"* ]]
}

@test "Starship nerd theme keeps the path block background on read-only paths" {
  command -v starship >/dev/null || skip "starship is not installed"
  ro="$tmp/readonly"
  mkdir -p "$ro"
  chmod 555 "$ro"

  run python3 - "$repo" "$ro" <<'PY'
import os
import re
import subprocess
import sys
import tomllib

repo, ro = sys.argv[1], sys.argv[2]
with open(os.path.join(repo, "themes", "starship-nerd.toml"), "rb") as handle:
    theme = tomllib.load(handle)
green = theme["palettes"]["catppuccin_mocha"]["green"]
green_rgb = tuple(int(green[i : i + 2], 16) for i in (1, 3, 5))
env = dict(os.environ,
           STARSHIP_CONFIG=os.path.join(repo, "themes", "starship-nerd.toml"),
           STARSHIP_SHELL="zsh", STARSHIP_LOG="error", TERM="xterm-256color")
env.pop("TMUX", None)
env.pop("TMUX_PANE", None)
try:
    prompt = subprocess.run(
        ["starship", "prompt", "--status", "0", "--terminal-width", "220"],
        cwd=ro, env=env, text=True, capture_output=True, check=True,
    ).stdout
finally:
    os.chmod(ro, 0o755)
text = prompt.replace("%{", "").replace("%}", "")
parts = re.split(r"(\x1b\[[0-9;]*m)", text)
fg = bg = None
chars = []
for part in parts:
    if part.startswith("\x1b["):
        codes = [int(code) if code else 0 for code in part[2:-1].split(";")]
        index = 0
        while index < len(codes):
            code = codes[index]
            if code == 0:
                fg = bg = None
            elif code == 38 and index + 4 < len(codes):
                fg = tuple(codes[index + 2 : index + 5])
                index += 4
            elif code == 48 and index + 4 < len(codes):
                bg = tuple(codes[index + 2 : index + 5])
                index += 4
            index += 1
    else:
        for char in part:
            chars.append((char, fg, bg))
directory = theme["directory"]
assert "[$read_only]($read_only_style)" in directory["format"]
assert "bg:green" in directory["read_only_style"]
padlocks = [i for i, (char, _, _) in enumerate(chars) if char == chr(0xF033E)]
if not padlocks:
    # root ignores the 0555 mode, so Starship shows no padlock in containers
    assert os.geteuid() == 0, "read-only padlock missing for a non-root user"
else:
    padlock = padlocks[0]
    cap = next(i for i in range(padlock + 1, len(chars)) if chars[i][0] == "\ue0b4")
    assert chars[padlock][2] == green_rgb, (chars[padlock], green_rgb)
    assert chars[cap][1] == green_rgb, (chars[cap], green_rgb)
PY
  [ "$status" -eq 0 ]
}

@test "Starship nerd theme uses the JetBrainsMono Nerd Font from the Brewfile" {
  for cask in font-jetbrains-mono-nerd-font font-caskaydia-cove-nerd-font font-iosevka-nerd-font; do
    grep -Fq "cask \"$cask\" # @profiles: workstation" "$repo/manifests/sources/Brewfile"
    grep -Fxq "cask \"$cask\"" "$repo/manifests/Brewfile"
  done
  ! grep -Fq 'font-0xproto-nerd-font' "$repo/manifests/sources/Brewfile"
  ! grep -Fq 'font-0xproto-nerd-font' "$repo/manifests/Brewfile"
  grep -Fq 'font-family = JetBrainsMono Nerd Font Mono' "$repo/home/dot_config/ghostty/conf.d/10-font.conf"
  grep -Fq 'font-family = CaskaydiaCove Nerd Font' "$repo/home/dot_config/ghostty/conf.d/10-font.conf"
  grep -Fq 'font-family = Iosevka Nerd Font' "$repo/home/dot_config/ghostty/conf.d/10-font.conf"
  grep -Fq 'font-family-bold = JetBrainsMono Nerd Font Mono' "$repo/home/dot_config/ghostty/conf.d/10-font.conf"
  ! grep -Fq '0xProto' "$repo/home/dot_config/ghostty/conf.d/10-font.conf"
}

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/local-overrides.bats
# @description Bats checks for the machine-local overrides SSOT in local/:
#              layout, init, validation, recursive permissions, Ghostty and
#              WezTerm loading, shared font spec and audit scorecard.
# @author      ca971
# @license     MIT
# @since       2026-12-30
# @see         docs/LOCAL-OVERRIDES.md, docs/LOCAL-OVERRIDES-AUDIT.md
# ═══════════════════════════════════════════════════════════════════════════

load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "machine-local overrides live only in the local SSOT" {
  run git -C "$repo" check-ignore -q local/wezterm/settings.lua
  [ "$status" -eq 0 ]
  run git -C "$repo" check-ignore -q local/ghostty/99-local.conf
  [ "$status" -eq 0 ]
  run git -C "$repo" check-ignore -q local/local.env
  [ "$status" -eq 0 ]

  ! git -C "$repo" ls-files --error-unmatch home/dot_config/wezterm/local/settings.lua >/dev/null 2>&1
  ! git -C "$repo" ls-files --error-unmatch home/dot_config/wezterm/local/colors.lua >/dev/null 2>&1
  ! git -C "$repo" ls-files --error-unmatch home/dot_config/ghostty/conf.d/99-local.conf >/dev/null 2>&1
  [ ! -e "$repo/home/dot_config/wezterm/local" ]
  [ ! -e "$repo/home/dot_config/ghostty/conf.d/99-local.conf" ]
  ! grep -Fq '!home/dot_config/wezterm/local/' "$repo/.gitignore"

  grep -Fq 'local", "wezterm"' "$repo/home/dot_config/wezterm/lib/path.lua"
  grep -Fq 'config-file = ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf' "$repo/home/dot_config/ghostty/config"
}

@test "local init scaffolds the SSOT without overwriting and dot local manages it" {
  fake="$tmp/fake-dotfiles"
  mkdir -p "$fake"
  ln -s "$repo/scripts" "$fake/scripts"
  ln -s "$repo/bin" "$fake/bin"

  run env DOTFILES_DIR="$fake" sh "$repo/scripts/init-local-overrides.sh"
  [ "$status" -eq 0 ]
  for file in local.env local.zsh local.bash local.fish local.ps1 README.md \
    ghostty/99-local.conf wezterm/settings.lua wezterm/colors.lua \
    wezterm/keybindings.lua wezterm/themes.lua; do
    [ -f "$fake/local/$file" ] || return 1
  done

  run python3 - "$fake/local" <<'PY'
import os
import stat
import sys
from pathlib import Path

root = Path(sys.argv[1])
assert stat.S_IMODE(root.stat().st_mode) == 0o700
for path in root.rglob("*"):
    mode = stat.S_IMODE(path.stat().st_mode)
    if path.is_dir():
        assert mode == 0o700, (path, oct(mode))
    else:
        assert mode == 0o600, (path, oct(mode))
PY
  [ "$status" -eq 0 ]

  printf '# custom local override\n' >"$fake/local/local.env"
  run env DOTFILES_DIR="$fake" sh "$repo/scripts/init-local-overrides.sh"
  [ "$status" -eq 0 ]
  grep -Fq '# custom local override' "$fake/local/local.env"

  run env DOTFILES_DIR="$fake" bash "$repo/home/dot_local/bin/executable_dot" local status
  [ "$status" -eq 0 ]
  [[ "$output" == *"local overrides  $fake/local"* ]]
  [[ "$output" == *"permissions      ok"* ]]

  run env DOTFILES_DIR="$fake" bash "$repo/home/dot_local/bin/executable_dot" local list
  [ "$status" -eq 0 ]
  [[ "$output" == *"wezterm/settings.lua"* ]]
  [[ "$output" == *"ghostty/99-local.conf"* ]]

  run env DOTFILES_DIR="$fake" bash "$repo/home/dot_local/bin/executable_dot" local path wezterm/settings.lua
  [ "$status" -eq 0 ]
  [ "$output" = "$fake/local/wezterm/settings.lua" ]

  run env DOTFILES_DIR="$fake" bash "$repo/home/dot_local/bin/executable_dot" local validate
  [ "$status" -eq 0 ]
  [[ "$output" == *"local overrides: OK"* ]]
}

@test "local validation rejects nested insecure permissions and syntax errors" {
  fake="$tmp/fake-dotfiles"
  mkdir -p "$fake/local/wezterm" "$fake/local/ghostty"
  chmod 700 "$fake" "$fake/local" "$fake/local/wezterm" "$fake/local/ghostty"
  printf 'return {}\n' >"$fake/local/wezterm/settings.lua"
  printf 'font-size = 14\n' >"$fake/local/ghostty/99-local.conf"
  chmod 600 "$fake/local/wezterm/settings.lua" "$fake/local/ghostty/99-local.conf"

  run env DOTFILES_DIR="$fake" sh "$repo/scripts/validate-local-overrides.sh"
  [ "$status" -eq 0 ]

  chmod 644 "$fake/local/wezterm/settings.lua"
  run env DOTFILES_DIR="$fake" sh "$repo/scripts/validate-local-overrides.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"insecure file mode 644"* ]]

  chmod 600 "$fake/local/wezterm/settings.lua"
  chmod 755 "$fake/local/ghostty"
  run env DOTFILES_DIR="$fake" sh "$repo/scripts/validate-local-overrides.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"insecure directory mode 755"* ]]
  chmod 700 "$fake/local/ghostty"

  command -v zsh >/dev/null || skip "zsh is not installed"
  printf 'if then\n' >"$fake/local/local.zsh"
  chmod 600 "$fake/local/local.zsh"
  run env DOTFILES_DIR="$fake" sh "$repo/scripts/validate-local-overrides.sh"
  [ "$status" -ne 0 ]
  [[ "$output" == *"syntax error in $fake/local/local.zsh"* ]]
}

@test "Ghostty loads machine-local overrides from local/ghostty/99-local.conf" {
  ghostty_bin=$(command -v ghostty 2>/dev/null || true)
  if [ -z "$ghostty_bin" ] && [ -x /Applications/Ghostty.app/Contents/MacOS/ghostty ]; then
    ghostty_bin=/Applications/Ghostty.app/Contents/MacOS/ghostty
  fi
  [ -n "$ghostty_bin" ] || skip "ghostty is not installed"
  [ -f "$HOME/.config/ghostty/config" ] || skip "ghostty config is not deployed"

  run env XDG_CONFIG_HOME="$HOME/.config" "$ghostty_bin" +show-config --no-pager
  [ "$status" -eq 0 ]
  [[ "$output" == *"font-family = JetBrainsMono Nerd Font Mono"* ]]
  [[ "$output" == *"font-family = CaskaydiaCove Nerd Font"* ]]
  [[ "$output" == *"font-family = Iosevka Nerd Font"* ]]

  mkdir -p "$HOME/dev/src/github.com/ca971/dotfiles/local/ghostty"
  chmod 700 "$HOME/dev" "$HOME/dev/src" "$HOME/dev/src/github.com" "$HOME/dev/src/github.com/ca971" \
    "$HOME/dev/src/github.com/ca971/dotfiles" "$HOME/dev/src/github.com/ca971/dotfiles/local" \
    "$HOME/dev/src/github.com/ca971/dotfiles/local/ghostty"
  printf 'font-size = 17\n' >"$HOME/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf"
  chmod 600 "$HOME/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf"
  run env XDG_CONFIG_HOME="$HOME/.config" "$ghostty_bin" +show-config --no-pager
  [ "$status" -eq 0 ]
  [[ "$output" == *"font-size = 17"* ]]
}

@test "WezTerm loads local overrides from DOTFILES_DIR/local/wezterm" {
  command -v wezterm >/dev/null || skip "wezterm is not installed"

  mkdir -p "$tmp/wxdg"
  ln -s "$repo/home/dot_config/wezterm" "$tmp/wxdg/wezterm"
  empty="$tmp/empty-dotfiles"
  mkdir -p "$empty"

  run env XDG_CONFIG_HOME="$tmp/wxdg" DOTFILES_DIR="$empty" WEZTERM_LOG=error \
    wezterm ls-fonts
  [ "$status" -eq 0 ]
  [[ "$output" == *'family="JetBrainsMono Nerd Font Mono"'* ]]
  [[ "$output" == *'family="CaskaydiaCove Nerd Font"'* ]]
  [[ "$output" == *'family="Iosevka Nerd Font"'* ]]
  [[ "$output" == *'weight="Bold"'* ]]
  [[ "$output" == *'weight="Light"'* ]]
  [[ "$output" == *'style="Italic"'* ]]

  fake="$tmp/fake-dotfiles"
  mkdir -p "$fake/local/wezterm"
  printf 'return { font = { family = "CaskaydiaCove Nerd Font", weight = "Regular", bold_weight = "Bold" } }\n' \
    >"$fake/local/wezterm/settings.lua"
  run env XDG_CONFIG_HOME="$tmp/wxdg" DOTFILES_DIR="$fake" WEZTERM_LOG=error \
    wezterm ls-fonts
  [ "$status" -eq 0 ]
  [[ "$output" == *'family="CaskaydiaCove Nerd Font"'* ]]
  [[ "$output" != *'family="JetBrainsMono Nerd Font Mono"'* ]]
}

@test "shared terminal font spec drives Ghostty and WezTerm" {
  run python3 - "$repo" <<'PY'
import sys
import tomllib
from pathlib import Path

repo = Path(sys.argv[1])
spec = tomllib.loads((repo / "definitions/terminal-fonts.toml").read_text())
font = spec["font"]
weights = spec["weights"]
ghostty = (repo / "home/dot_config/ghostty/conf.d/10-font.conf").read_text()
wezterm = (repo / "home/dot_config/wezterm/core/font_spec.lua").read_text()

assert f'family = "{font["family"]}"' in wezterm
fallbacks = ", ".join(f'"{item}"' for item in font["fallbacks"])
assert f"fallbacks = {{ {fallbacks} }}" in wezterm
for family in [font["family"], *font["fallbacks"]]:
    for prefix in ("font-family", "font-family-bold", "font-family-italic", "font-family-bold-italic"):
        assert f"{prefix} = {family}" in ghostty, (prefix, family)
for key, entry in weights.items():
    italic = "true" if entry["italic"] else "false"
    assert f'{key} = {{ weight = "{entry["weight"]}", italic = {italic} }}' in wezterm, key
    style = entry["weight"] + (" Italic" if entry["italic"] else "")
    assert style in ghostty, (key, style)
PY
  [ "$status" -eq 0 ]
}

@test "local overrides audit scorecard reaches 9.5/10" {
  run python3 - "$repo" <<'PY'
import re
import sys
from pathlib import Path

text = Path(sys.argv[1], "docs", "LOCAL-OVERRIDES-AUDIT.md").read_text()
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

@test "legacy terminal-local overrides migrate into the local SSOT" {
  fake="$tmp/legacy-repo"
  mkdir -p "$fake/home" "$fake/scripts"
  legacy_home="$tmp/legacy-home"
  mkdir -p "$legacy_home/.config/wezterm/local" "$legacy_home/.config/ghostty/conf.d"
  printf 'return { font = { size = 15 } }\n' >"$legacy_home/.config/wezterm/local/settings.lua"
  printf 'return {}\n' >"$legacy_home/.config/wezterm/local/colors.lua"
  printf 'font-size = 15\n' >"$legacy_home/.config/ghostty/conf.d/99-local.conf"

  script="$tmp/migrate-legacy.sh"
  sed "s#{{ .chezmoi.sourceDir }}#$fake/home#" \
    "$repo/home/run_onchange_after_migrate-legacy-local-overrides.sh.tmpl" >"$script"
  chmod +x "$script"

  run env HOME="$legacy_home" sh "$script"
  [ "$status" -eq 0 ]
  [ -f "$fake/local/wezterm/settings.lua" ]
  [ -f "$fake/local/wezterm/colors.lua" ]
  [ -f "$fake/local/ghostty/99-local.conf" ]
  grep -Fq 'font-size = 15' "$fake/local/ghostty/99-local.conf"
  [ ! -e "$legacy_home/.config/wezterm/local" ]
  [ ! -e "$legacy_home/.config/ghostty/conf.d/99-local.conf" ]

  run python3 - "$fake/local" <<'PY'
import stat
import sys
from pathlib import Path

root = Path(sys.argv[1])
assert stat.S_IMODE(root.stat().st_mode) == 0o700
for path in root.rglob("*"):
    mode = stat.S_IMODE(path.stat().st_mode)
    assert mode == (0o700 if path.is_dir() else 0o600), (path, oct(mode))
PY
  [ "$status" -eq 0 ]

  printf -- '-- existing SSOT wins\nreturn { font = { size = 16 } }\n' >"$fake/local/wezterm/settings.lua"
  mkdir -p "$legacy_home/.config/wezterm/local"
  printf 'return { font = { size = 99 } }\n' >"$legacy_home/.config/wezterm/local/settings.lua"
  run env HOME="$legacy_home" sh "$script"
  [ "$status" -eq 0 ]
  grep -Fq 'size = 16' "$fake/local/wezterm/settings.lua"
  [ ! -e "$legacy_home/.config/wezterm/local" ]
}

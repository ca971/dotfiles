#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/configs.bats
# @description Bats tests for managed configuration deployment and
#              constraints.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


load helpers

setup() {
  setup_dotfiles
}

teardown() {
  teardown_dotfiles
}

@test "yt-dlp configuration and bgutil plugin are deployed" {
  [ -f "$HOME/.config/yt-dlp/config" ]
  [ -f "$HOME/.config/yt-dlp/plugins/bgutil-ytdlp-pot-provider/yt_dlp_plugins/extractor/getpot_bgutil.py" ]
  [ -f "$HOME/.config/yt-dlp/plugins/bgutil-ytdlp-pot-provider/yt_dlp_plugins/extractor/getpot_bgutil_http.py" ]
  [ -f "$HOME/.config/yt-dlp/plugins/bgutil-ytdlp-pot-provider/yt_dlp_plugins/extractor/getpot_bgutil_script.py" ]
  grep -Fq -- '--remote-components ejs:github' "$HOME/.config/yt-dlp/config"
  grep -Fq -- '--extractor-args "youtubepot-bgutilhttp:base_url=http://127.0.0.1:4416"' "$HOME/.config/yt-dlp/config"
  grep -Fq -- '--no-playlist' "$HOME/.config/yt-dlp/config"
}

@test "local permission audit rejects insecure modes" {
  mkdir -p "$HOME/local"
  chmod 700 "$HOME/local"
  printf 'x\n' >"$HOME/local/local.env"
  chmod 644 "$HOME/local/local.env"

  run env DOTFILES_LOCAL_DIR="$HOME/local" \
    DOTFILES_GIT_CONFIG_DIR="$HOME/no-git" \
    sh "$repo/scripts/audit-local-permissions.sh"
  [ "$status" -ne 0 ]

  chmod 600 "$HOME/local/local.env"
  run env DOTFILES_LOCAL_DIR="$HOME/local" \
    DOTFILES_GIT_CONFIG_DIR="$HOME/no-git" \
    sh "$repo/scripts/audit-local-permissions.sh"
  [ "$status" -eq 0 ]
}

@test "supply-chain pins are present" {
  ! grep -RInE 'uses: [^#]*@v[0-9]' "$repo/.github/workflows"
  grep -Fq 'debian:bookworm-slim@sha256:' "$repo/.github/workflows/linux-cleanroom.yml"
  grep -Fq 'fedora:latest@sha256:' "$repo/.github/workflows/linux-cleanroom.yml"
  grep -Fq 'archlinux:latest@sha256:' "$repo/.github/workflows/linux-cleanroom.yml"
  [ -s "$repo/home/dot_config/nix/flake.lock" ]
}

@test "yt-dlp plugin files are valid Python" {
  run python3 -m py_compile \
    "$HOME/.config/yt-dlp/plugins/bgutil-ytdlp-pot-provider/yt_dlp_plugins/extractor/getpot_bgutil.py" \
    "$HOME/.config/yt-dlp/plugins/bgutil-ytdlp-pot-provider/yt_dlp_plugins/extractor/getpot_bgutil_http.py" \
    "$HOME/.config/yt-dlp/plugins/bgutil-ytdlp-pot-provider/yt_dlp_plugins/extractor/getpot_bgutil_script.py"
  [ "$status" -eq 0 ]
}

@test "yt-dlp loads the ported plugin when available" {
  if command -v yt-dlp >/dev/null 2>&1; then
    run yt-dlp --ignore-config \
      --plugin-dirs "$HOME/.config/yt-dlp/plugins" --version
    [ "$status" -eq 0 ]
  fi
}

@test "atuin configuration and theme are deployed" {
  [ -f "$HOME/.config/atuin/config.toml" ]
  [ -f "$HOME/.config/atuin/themes/power.toml" ]
  run python3 -c 'import sys, tomllib; c = tomllib.load(open(sys.argv[1], "rb")); t = tomllib.load(open(sys.argv[2], "rb")); assert c["search_mode"] == "fuzzy"; assert c["theme"]["name"] == "marine"; assert t["Base"] == "#cdd6f4"' \
    "$HOME/.config/atuin/config.toml" \
    "$HOME/.config/atuin/themes/power.toml"
  [ "$status" -eq 0 ]
}

@test "topgrade, hushlogin, ruby and colima configs are deployed" {
  [ -f "$HOME/.config/topgrade.toml" ]
  [ -f "$HOME/.hushlogin" ]
  [ ! -s "$HOME/.hushlogin" ]
  [ -f "$HOME/.default-gems" ]
  [ ! -e "$HOME/.default__gems" ]
  [ -f "$HOME/.gemrc" ]
  [ -f "$HOME/.bundle/config" ]
  grep -Fq 'solargraph' "$HOME/.default-gems"
  grep -Fq 'rubygems.org' "$HOME/.gemrc"
  grep -Fq 'BUNDLE_JOBS' "$HOME/.bundle/config"
  [ -f "$HOME/.config/colima/colima.yaml" ]
  grep -Fq 'cpu: 4' "$HOME/.config/colima/colima.yaml"
  run python3 -c 'import sys, tomllib; d = tomllib.load(open(sys.argv[1], "rb")); assert "just generate" in d["post_commands"]["99 - SSOT regenerate"]; assert "ssot/generators" not in d["post_commands"]["99 - SSOT regenerate"]; assert "ollama-sync.py" in d["commands"]["06 - Ollama Models Sync"]' "$HOME/.config/topgrade.toml"
  [ "$status" -eq 0 ]
}

@test "nix configuration includes its flake support files" {
  [ -f "$HOME/.config/nix/flake.nix" ]
  [ -f "$HOME/.config/nix/nix.conf" ]
  [ -f "$HOME/.config/nix/registry.json" ]
  [ -f "$HOME/.config/nix/overlays/default.nix" ]
  [ -f "$HOME/.config/nix/packages/common.nix" ]
  [ -f "$HOME/.config/nix/shells/python.nix" ]
  [ ! -e "$HOME/.config/nix/templates" ]
  run python3 -c 'import pathlib, re, sys; f = pathlib.Path(sys.argv[1]); refs = set(re.findall(r"\./([A-Za-z0-9_./-]+)", f.read_text())); missing = sorted(r for r in refs if not (f.parent / r).exists()); assert not missing, missing' "$HOME/.config/nix/flake.nix"
  [ "$status" -eq 0 ]
  run python3 -c 'import pathlib, sys; t = pathlib.Path(sys.argv[1]).read_text(); assert "devShells" in t; assert "packages =" not in t; assert "templates =" not in t' "$HOME/.config/nix/flake.nix"
  [ "$status" -eq 0 ]
}

@test "uv, gpg and theme files are deployed" {
  [ -f "$HOME/.config/uv/uv.toml" ]
  [ -f "$HOME/.local/share/gnupg/gpg.conf" ]
  [ -f "$HOME/.local/share/gnupg/gpg-agent.conf" ]
  [ -f "$HOME/.local/share/gnupg/dirmngr.conf" ]
  [ ! -e "$HOME/.local/share/gnupg/common.conf" ]
  [ -f "$HOME/themes/fzf-theme.zsh" ]
  run python3 -c 'import sys, tomllib; d = tomllib.load(open(sys.argv[1], "rb")); assert d["python-preference"] == "managed"; assert d["python-downloads"] == "auto"' "$HOME/.config/uv/uv.toml"
  [ "$status" -eq 0 ]
  grep -Fq 'auto-key-retrieve' "$HOME/.local/share/gnupg/gpg.conf"
  grep -Fq 'keyid-format 0xlong' "$HOME/.local/share/gnupg/gpg.conf"
  grep -Fq 'keyserver hkps://keys.openpgp.org' "$HOME/.local/share/gnupg/gpg.conf"
  grep -Fq 'keyserver-options no-honor-keyserver-url include-revoked' "$HOME/.local/share/gnupg/gpg.conf"
  grep -Fq 'trust-model tofu+pgp' "$HOME/.local/share/gnupg/gpg.conf"
  ! grep -Fq 'use-keyboxd' "$HOME/.local/share/gnupg/gpg.conf"
  grep -Fq 'default-cache-ttl 600' "$HOME/.local/share/gnupg/gpg-agent.conf"
  grep -Fq 'max-cache-ttl 7200' "$HOME/.local/share/gnupg/gpg-agent.conf"
  grep -Fq 'no-allow-external-cache' "$HOME/.local/share/gnupg/gpg-agent.conf"
  ! grep -Eq '^[[:space:]]*enable-ssh-support' "$HOME/.local/share/gnupg/gpg-agent.conf"
  grep -Fq 'keyserver hkps://keys.openpgp.org' "$HOME/.local/share/gnupg/dirmngr.conf"
  grep -Fq 'connect-timeout 10' "$HOME/.local/share/gnupg/dirmngr.conf"
  run python3 -c 'import os, stat, sys; assert stat.S_IMODE(os.stat(sys.argv[1]).st_mode) == 0o700; assert all(stat.S_IMODE(os.stat(p).st_mode) == 0o600 for p in sys.argv[2:])' "$HOME/.local/share/gnupg" "$HOME/.local/share/gnupg/gpg.conf" "$HOME/.local/share/gnupg/gpg-agent.conf" "$HOME/.local/share/gnupg/dirmngr.conf"
  [ "$status" -eq 0 ]
}

@test "GPG docs pin GitHub web-flow trust and Git remains SSH-signed" {
  grep -Fq '968479A1AFF927E37D1A566BB5690EEEBB952194' "$repo/docs/GPG.md"
  grep -Fq 'https://github.com/web-flow.gpg' "$repo/docs/GPG.md"
  grep -Fq 'enable-ssh-support' "$repo/docs/GPG.md"
  grep -Fq 'docs/GPG.md' "$repo/README.md"
  grep -Fq 'GPG.md' "$repo/docs/CHEATSHEET.md"
  run git config --get gpg.format
  [ "$status" -eq 0 ]
  [ "$output" = ssh ]
  run git config --get commit.gpgsign
  [ "$status" -eq 0 ]
  [ "$output" = true ]
}

@test "gpg-info reports managed GPG configs and zero secret keys" {
  command -v gpg >/dev/null || skip "gpg is not installed"
  case "$(uname -s)" in
    Darwin) zsh_platform=darwin ;;
    Linux) zsh_platform=linux ;;
    *) skip "unsupported platform for gpg-info test" ;;
  esac
  run env DOTFILES_DIR="$repo" ZSH_PLATFORM="$zsh_platform" zsh -fc '
    has() { command -v -- "$1" >/dev/null 2>&1; }
    log_debug() { :; }
    source "$DOTFILES_DIR/tools/gpg.zsh"
    gpg-info
  '
  [ "$status" -eq 0 ]
  [[ "$output" == *"gpg.conf:"*"managed by chezmoi"* ]]
  [[ "$output" == *"gpg-agent.conf:"*"managed by chezmoi"* ]]
  [[ "$output" == *"dirmngr.conf:"*"managed by chezmoi"* ]]
  [[ "$output" == *"Secret:     0 keys"* ]]
  [[ "$output" != *"not linked"* ]]
}

@test "theme helpers load from the deployed themes directory" {
  run env DOTFILES_DIR="$repo" DOTFILES_STARSHIP_THEME=nerd DOTFILES_STARSHIP_WSL=0 sh -c '. "$1"; printf "%s\n" "$STARSHIP_CONFIG"' sh "$repo/themes/starship-selector.sh"
  [ "$status" -eq 0 ]
  [ "$output" = "$repo/themes/starship-nerd.toml" ]
  run env FZF_DEFAULT_OPTS="" zsh -fc 'source "$HOME/themes/fzf-theme.zsh"; print -r -- "$FZF_DEFAULT_OPTS"'
  [ "$status" -eq 0 ]
  [[ "$output" == *"--color="* ]]
}

@test "ollama-sync helper is executable and prints help" {
  [ -x "$repo/bin/ollama-sync.py" ]
  run python3 "$repo/bin/ollama-sync.py" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Automated Ollama Model Synchronizer"* ]]
  grep -Fq 'NO_COLOR' "$repo/bin/ollama-sync.py"
  grep -Fq 'stdin=subprocess.DEVNULL' "$repo/bin/ollama-sync.py"
  grep -Fq 'capture_output=True' "$repo/bin/ollama-sync.py"
}

@test "per-command completion generators are not duplicated" {
  ! grep -Eq 'completion zsh > _|completions zsh > _|--completions zsh > _|--gen-completion zsh > _' \
    "$repo/home/dot_config/zsh/plugins-extra.zsh"
  ! grep -Eq 'OMZP::docker/completions/_docker|OMZP::docker-compose/_docker-compose|OMZP::pip/_pip' \
    "$repo/home/dot_config/zsh/plugins-extra.zsh"
  ! grep -Rq '_dotfiles_cached_init.*completion' "$repo/tools"
  [ ! -e "$repo/tools/devbox.zsh" ]
  grep -Fq 'carapace' "$repo/tools/carapace.zsh"
}

@test "Ghostty and WezTerm configuration trees are deployed by chezmoi" {
  [ -f "$HOME/.config/ghostty/config" ]
  [ ! -e "$HOME/.config/ghostty/conf.d/99-local.conf" ]
  [ -f "$HOME/.config/ghostty/scripts/sync-theme.lua" ]
  [ -f "$HOME/.config/ghostty/theme/palettes/tokyonight-night.lua" ]
  [ ! -e "$HOME/.config/ghostty/conf.d/40-window.conf.old" ]
  grep -Fq 'config-file = ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf' "$HOME/.config/ghostty/config"

  run python3 - "$HOME/.config/ghostty/config" <<'PY'
import re
import sys
from pathlib import Path

config = Path(sys.argv[1])
root = config.parent
modules = re.findall(r"^config-file\s*=\s*(\S+)\s*$", config.read_text(), re.M)
assert modules, "no config-file directives"
for module in modules:
    if module.startswith("?~/dev/src/github.com/ca971/dotfiles/local/ghostty/"):
        continue
    assert (root / module).is_file(), module
PY
  [ "$status" -eq 0 ]

  [ -f "$HOME/.config/wezterm/wezterm.lua" ]
  [ -f "$HOME/.config/wezterm/core/init.lua" ]
  [ -f "$HOME/.config/wezterm/core/font_spec.lua" ]
  [ ! -e "$HOME/.config/wezterm/local" ]
  [ ! -e "$HOME/.config/wezterm/.tmuxp.yaml" ]
  grep -Fq 'local", "wezterm"' "$HOME/.config/wezterm/lib/path.lua"
}

@test "Ghostty 1.4 audit invariants hold" {
  g="$HOME/.config/ghostty"

  # One palette path: active.lua -> sync-theme.lua -> 20-colors.conf.
  grep -Fq 'return "tokyonight-night"' "$g/theme/active.lua"
  grep -Fq 'Active palette: Tokyo Night' "$g/conf.d/20-colors.conf"
  grep -Fq 'foreground = #c0caf5' "$g/conf.d/20-colors.conf"
  grep -Fq 'background = #1a1b26' "$g/conf.d/20-colors.conf"
  ! grep -Fq 'Catppuccin' "$g/conf.d/20-colors.conf"
  grep -Fq 'config-file = ?~/dev/src/github.com/ca971/dotfiles/local/ghostty/99-local.conf' "$g/config"

  # Shared font spec: primary JetBrainsMono Nerd Font Mono + CaskaydiaCove and
  # Iosevka Nerd Font fallbacks, with explicit styles for all four slots.
  for family in 'JetBrainsMono Nerd Font Mono' 'CaskaydiaCove Nerd Font' 'Iosevka Nerd Font'; do
    grep -Fqx "font-family = $family" "$g/conf.d/10-font.conf"
    grep -Fqx "font-family-bold = $family" "$g/conf.d/10-font.conf"
    grep -Fqx "font-family-italic = $family" "$g/conf.d/10-font.conf"
    grep -Fqx "font-family-bold-italic = $family" "$g/conf.d/10-font.conf"
  done
  grep -Fq 'font-style = Regular' "$g/conf.d/10-font.conf"
  grep -Fq 'font-style-bold = Bold' "$g/conf.d/10-font.conf"
  grep -Fq 'font-style-italic = Italic' "$g/conf.d/10-font.conf"
  grep -Fq 'font-style-bold-italic = Bold Italic' "$g/conf.d/10-font.conf"
  ! grep -Fq '0xProto' "$g/conf.d/10-font.conf"
  ! grep -Fq 'JetBrainsMono NFM' "$g/conf.d/10-font.conf"
  ! grep -Fq 'JetBrains Mono Bold' "$g/conf.d/10-font.conf"
  ! grep -Rq 'Symbols Nerd Font Mono' "$g/conf.d"
  ! grep -Rq '^font-codepoint-map' "$g/conf.d"

  # Ghostty 1.4 option names and key audit fixes.
  ! grep -REq '^[[:space:]]*(scrollback-limit|background-blur-radius|bold-is-bright)[[:space:]]*=' "$g/conf.d"
  grep -Fq 'scrollback-limit-bytes = 100000000' "$g/conf.d/80-performance.conf"
  grep -Fq 'background-blur = 10' "$g/conf.d/40-window.conf"
  grep -Fq 'window-padding-balance = true' "$g/conf.d/40-window.conf"
  grep -Fq 'window-padding-color = extend' "$g/conf.d/40-window.conf"
  grep -Fq 'split-preserve-zoom = navigation' "$g/conf.d/40-window.conf"
  grep -Fq 'quick-terminal-size = 40%' "$g/conf.d/40-window.conf"
  grep -Fq 'notify-on-command-finish = unfocused' "$g/conf.d/75-notifications.conf"
  grep -Fq 'notify-on-command-finish-action = no-bell,notify' "$g/conf.d/75-notifications.conf"
  grep -Fq 'shell-integration-features = cursor,sudo,title,path,ssh-env,ssh-terminfo' "$g/conf.d/00-core.conf"
  grep -Fq 'window-vsync = true' "$g/conf.d/85-platform.conf"
  grep -Fq 'config-file = conf.d/75-notifications.conf' "$g/config"
}

@test "WezTerm audit invariants hold" {
  w="$HOME/.config/wezterm"

  # Shared generated font spec: primary + fallbacks and weight faces.
  grep -Fq 'family = "JetBrainsMono Nerd Font Mono"' "$w/core/font_spec.lua"
  grep -Fq 'fallbacks = { "CaskaydiaCove Nerd Font", "Iosevka Nerd Font" }' "$w/core/font_spec.lua"
  grep -Fq 'regular = { weight = "Regular", italic = false }' "$w/core/font_spec.lua"
  grep -Fq 'bold = { weight = "Bold", italic = false }' "$w/core/font_spec.lua"
  grep -Fq 'italic = { weight = "Regular", italic = true }' "$w/core/font_spec.lua"
  grep -Fq 'bold_italic = { weight = "Bold", italic = true }' "$w/core/font_spec.lua"
  grep -Fq 'light = { weight = "Light", italic = false }' "$w/core/font_spec.lua"
  grep -Fq 'extralight = { weight = "ExtraLight", italic = false }' "$w/core/font_spec.lua"
  grep -Fq 'family = "JetBrainsMono Nerd Font Mono"' "$w/core/settings.lua"
  grep -Fq 'weight = "Regular"' "$w/core/settings.lua"
  grep -Fq 'bold_weight = "Bold"' "$w/core/settings.lua"
  grep -Fq 'swallow_mouse_click_on_window_focus = false' "$w/core/settings.lua"
  grep -Fq 'swallow_mouse_click_on_window_focus = true' "$w/core/settings.lua"
  grep -Fq 'swallow_mouse_click_on_window_focus' "$w/core/appearance.lua"
  ! grep -Fq 'family = "JetBrainsMono NFM"' "$w/core/settings.lua"

  # Machine-local overrides load from the SSOT local/wezterm directory only.
  grep -Fq 'local", "wezterm"' "$w/lib/path.lua"
  ! grep -Fq 'require("local.themes")' "$w/themes/init.lua"
  grep -Fq 'load_local_override("keybindings")' "$w/core/init.lua"

  # Local colour overrides flow through the getters into the terminal scheme.
  grep -Fq 'split = Colors.ui("split")' "$w/core/colors.lua"
  grep -Fq 'foreground = Colors.base("text")' "$w/core/colors.lua"
  grep -Fq '"#15161e"' "$w/themes/tokyo_night.lua"

  # One opacity control; no double background layer, dead fallback or setting.
  ! grep -Fq 'source = { Color = Colors.base("base") }' "$w/core/appearance.lua"
  ! grep -Fq 'background = #background' "$w/core/appearance.lua"
  ! grep -Fq 'Noto Sans Mono' "$w/core/settings.lua"
  ! grep -Fq 'refresh_interval' "$w/core/settings.lua"

  # No destructive old-repository helper and no malformed LuaCATS headers.
  ! grep -Fq 'wezterm-enterprise.git' "$repo/tools/wezterm.zsh"
  ! grep -Fq '_wezterm_auto_setup' "$repo/tools/wezterm.zsh"
  ! grep -Fq 'wezterm-reinstall' "$repo/tools/wezterm.zsh"
  grep -Fq 'managed by chezmoi' "$repo/tools/wezterm.zsh"
  ! grep -REq '@module "[^"]+""' "$w"

  if command -v wezterm >/dev/null 2>&1; then
    run bash -c 'cd "$1" && wezterm --config-file wezterm.lua show-keys' _ "$w"
    [ "$status" -eq 0 ]
  fi
}

@test "Herdr configuration is deployed, valid and wired into zsh completion" {
  [ -f "$HOME/.config/herdr/config.toml" ]
  [ -f "$repo/tools/herdr.zsh" ]
  grep -Fq 'herdr-completion.zsh' "$repo/tools/herdr.zsh"
  grep -Fq 'completion zsh' "$repo/tools/herdr.zsh"
  run env HERDR_CONFIG_PATH="$repo/home/dot_config/herdr/config.toml" herdr config check
  [ "$status" -eq 0 ]
  run python3 - "$repo/home/dot_config/herdr/config.toml" <<'PY'
import sys
import tomllib
from pathlib import Path

cfg = tomllib.loads(Path(sys.argv[1]).read_text())
keys = cfg["keys"]
commands = keys["command"]
assert cfg["onboarding"] is False
assert cfg["theme"]["name"] == "tokyo-night"
assert keys["prefix"] == ["ctrl+space", "ctrl+b"]
assert keys["reload_config"] == "prefix+r"
assert keys["resize_mode"] == "prefix+shift+r"
assert keys["detach"] == ["prefix+d", "prefix+q"]
assert keys["move_tab_previous"] == ["ctrl+shift+left"]
assert keys["move_tab_next"] == ["ctrl+shift+right"]
assert keys["copy_mode"] == "prefix+["
assert keys["last_pane"] == "prefix+;"
assert keys["previous_workspace"] == ["ctrl+shift+[", "ctrl+{"]
assert keys["next_workspace"] == ["ctrl+shift+]", "ctrl+}"]
assert keys["goto"] == "prefix+u"
assert keys["previous_tab"] == ["prefix+p", "ctrl+alt+["]
assert keys["resize_pane_left"] == "prefix+shift+h"
assert keys["resize_pane_right"] == "prefix+shift+l"
assert keys["focus_pane_left"] == ["prefix+h", "ctrl+alt+h"]
assert any(cmd["key"] == "prefix+o" and cmd["type"] == "shell" for cmd in commands)
assert any(cmd["key"] == "prefix+g" and cmd["type"] == "pane" and "lazygit" in cmd["command"] for cmd in commands)
assert any(cmd["key"] == "prefix+alt+g" and cmd["type"] == "popup" for cmd in commands)
assert any(cmd["key"] == "ctrl+alt+shift+up" and "herdr-move-workspace up" in cmd["command"] for cmd in commands)
assert any(cmd["key"] == "ctrl+alt+shift+down" for cmd in commands)
assert not any(cmd["key"] in {"ctrl+shift+up", "ctrl+shift+down"} for cmd in commands)
assert cfg["ui"]["prompt_new_tab_name"] is False
assert cfg["ui"]["window_title"] == "{workspace}: {terminal_title}"
assert cfg["ui"]["sidebar_start_collapsed"] is True
assert cfg["ui"]["sidebar_width"] == 20
assert cfg["ui"]["pane_gaps"] is False
assert cfg["ui"]["tab_bar_position"] == "bottom"
assert cfg["ui"]["copy_on_select"] is False
assert cfg["ui"]["agent_panel_sort"] == "priority"
assert cfg["ui"]["status_indicators"] == "symbols"
assert cfg["ui"]["sidebar"]["agents"]["rows_by_agent"]["claude"] == [["state_icon", "machine", "workspace", "tab"], ["terminal_title_stripped"]]
assert cfg["ui"]["sound"]["agents"]["claude"] == "off"
assert cfg["ui"]["toast"]["delivery"] == "system"
assert cfg["session"]["resume_agents_on_restore"] is True
assert cfg["experimental"]["pane_history"] is True
plugin_actions = {
    "prefix+alt+p": "ray.plugin-manager.open",
    "prefix+alt+r": "persiyanov.reviewr.toggle",
    "prefix+f": "herdr-file-viewer.open-file-viewer",
    "prefix+shift+f": "herdr-file-viewer.open-file-viewer-tab",
    "prefix+alt+k": "herdr-bar.open",
    "prefix+a": "annotate.capture",
    "prefix+shift+a": "annotate.copy-context",
    "prefix+ctrl+a": "annotate.copy-archive",
    "prefix+ctrl+v": "annotate.paste-archive",
    "prefix+ctrl+s": "annotate.send-archive",
    "prefix+m": "annotate.manage",
    "prefix+ctrl+o": "annotate.last-newest",
    "prefix+alt+o": "annotate.open",
}
actual_plugins = {
    cmd["key"]: cmd["command"]
    for cmd in commands
    if cmd["type"] == "plugin_action"
}
assert actual_plugins == plugin_actions, actual_plugins
PY
  [ "$status" -eq 0 ]
  [ -x "$repo/home/dot_local/bin/executable_herdr-move-workspace" ]
  run bash -n "$repo/home/dot_local/bin/executable_herdr-move-workspace"
  [ "$status" -eq 0 ]
  run "$repo/home/dot_local/bin/executable_herdr-move-workspace"
  [ "$status" -eq 2 ]
}

@test "gwq configuration and shell integration are deployed" {
  [ -f "$HOME/.config/gwq/config.toml" ]
  [ -f "$repo/tools/gwq.zsh" ]
  grep -Fq 'gwq-completion.zsh' "$repo/tools/gwq.zsh"
  grep -Fq 'command rm -f -- "$_gwq_cache"' "$repo/tools/gwq.zsh"
  run grep -Fq 'command rm -f -- "$_gwq_cache"' "$repo/tools/gwq.zsh"
  [ "$status" -eq 0 ]
  grep -Fq 'gwq = "aqua:d-kuro/gwq"' "$repo/.mise.toml"
  grep -Fq 'gwq = "aqua:d-kuro/gwq"' "$repo/home/dot_config/mise/config.toml"
  grep -Fq 'gwq = "latest"' "$repo/home/dot_config/mise/conf.d/20-tools.toml"
  grep -Fq '"gwq"' "$repo/definitions/profiles.toml"

  run gwq config list
  [ "$status" -eq 0 ]
  [[ "$output" == *"worktree.basedir = "*"dev/worktrees"* ]]
  [[ "$output" == *"naming.template = {{.Host}}/{{.Owner}}/{{.Repository}}={{.Branch}}"* ]]
  [[ "$output" == *"cd.launch_shell = false"* ]]
  [[ "$output" == *"cd.auto_cd_on_add = true"* ]]

  run gwq completion zsh
  [ "$status" -eq 0 ]
  [[ "$output" == *"__gwq_shim_cd"* ]]
  [[ "$output" == *"gwq() {"* ]]

  run python3 - "$repo/home/dot_config/gwq/config.toml" <<'PY'
import sys
import tomllib
from pathlib import Path

cfg = tomllib.loads(Path(sys.argv[1]).read_text())
assert cfg["worktree"] == {"basedir": "~/dev/worktrees", "auto_mkdir": True}
assert cfg["naming"]["template"] == "{{.Host}}/{{.Owner}}/{{.Repository}}={{.Branch}}"
assert cfg["naming"]["sanitize_chars"] == {"/": "-", ":": "-"}
assert cfg["finder"]["preview"] is True
assert cfg["cd"] == {"launch_shell": False, "auto_cd_on_add": True}
assert cfg["ui"] == {"icons": True, "tilde_home": True}
PY
  [ "$status" -eq 0 ]
}

@test "Neovim TOML support uses tombi and the tombi user config is deployed" {
  [ -f "$HOME/.config/nvim/lua/langs/toml.lua" ]
  [ -f "$HOME/.config/tombi/config.toml" ]
  grep -Fq 'tombi = {}' "$HOME/.config/nvim/lua/langs/toml.lua"
  ! grep -Fq 'taplo = {' "$HOME/.config/nvim/lua/langs/toml.lua"
  grep -Fq '"tombi"' "$HOME/.config/nvim/lua/langs/toml.lua"
  grep -Fq 'tombi lint' "$HOME/.config/nvim/lua/langs/toml.lua"
  grep -Fq 'tombi format' "$HOME/.config/nvim/lua/langs/toml.lua"
  ! grep -Fq 'check_taplo' "$HOME/.config/nvim/lua/langs/toml.lua"
  grep -Fq 'tombi = "1.12.10"' "$repo/home/dot_config/mise/conf.d/20-tools.toml"
  grep -Fq '[[tools.tombi]]' "$repo/home/dot_config/mise/mise.lock"
  grep -Fq 'string-quote-style = "preserve"' "$HOME/.config/tombi/config.toml"
  grep -Fq 'table-keys-order.enabled = false' "$HOME/.config/tombi/config.toml"
  [ -f "$repo/tombi.toml" ]
  grep -Fq 'string-quote-style = "preserve"' "$repo/tombi.toml"
  grep -Fq 'array-values-order.enabled = false' "$repo/tombi.toml"
  grep -Fq 'automatic_enable = false' "$repo/home/dot_config/nvim/lua/plugins/code/lsp/lspconfig.lua"
  grep -Fq 'automatic_enable = false' "$repo/home/dot_config/nvim/lua/plugins/code/lsp/mason.lua"
  grep -Fq 'taplo = { enabled = false }' "$HOME/.config/nvim/lua/langs/toml.lua"
  grep -Fq 'server_opts.enabled ~= false' "$HOME/.config/nvim/lua/plugins/code/lsp/lspconfig.lua"
  python3 - "$HOME/.config/nvim/settings.lua" <<'PY2'
import re, sys
text = open(sys.argv[1]).read()
block = re.search(r"languages\s*=\s*\{.*?enabled\s*=\s*\{(.*?)\}", text, re.S)
assert block and '"toml"' in block.group(1), "toml language module not enabled"
PY2
}

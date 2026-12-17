#!/usr/bin/env bats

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
  [ -f "$HOME/.config/colima/ssh_config" ]
  grep -Fq 'cpu: 4' "$HOME/.config/colima/colima.yaml"
  grep -Fq 'Host colima' "$HOME/.config/colima/ssh_config"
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
  [ -f "$HOME/.config/nix/templates/rust/flake.nix" ]
  run python3 -c 'import pathlib, re, sys; f = pathlib.Path(sys.argv[1]); refs = set(re.findall(r"\./([A-Za-z0-9_./-]+)", f.read_text())); missing = sorted(r for r in refs if not (f.parent / r).exists()); assert not missing, missing' "$HOME/.config/nix/flake.nix"
  [ "$status" -eq 0 ]
}

@test "ollama-sync helper is executable and prints help" {
  [ -x "$repo/bin/ollama-sync.py" ]
  run python3 "$repo/bin/ollama-sync.py" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Automated Ollama Model Synchronizer"* ]]
}

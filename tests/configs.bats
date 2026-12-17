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

@test "ollama-sync helper is executable and prints help" {
  [ -x "$repo/bin/ollama-sync.py" ]
  run python3 "$repo/bin/ollama-sync.py" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Automated Ollama Model Synchronizer"* ]]
}

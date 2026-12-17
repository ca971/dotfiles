#!/usr/bin/env bats

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "package manifests are present" {
  [ -s "$repo/manifests/Brewfile" ]
  [ -s "$repo/manifests/Brewfile.mas" ]
  [ -s "$repo/manifests/Brewfile.vscode" ]
  [ -s "$repo/manifests/uv-tools.txt" ]
}

@test "Brewfile includes formulae and casks used by the workstation" {
  grep -q '^tap "libracoder/kiri"' "$repo/manifests/Brewfile"
  grep -q '^brew "mise"' "$repo/manifests/Brewfile"
  grep -q '^cask "comfy"' "$repo/manifests/Brewfile"
  grep -q '^cask "visual-studio-code"' "$repo/manifests/Brewfile"
}

@test "uv manifest pins versions and preserves yt-dlp extras" {
  grep -q '^ansible==14.7.0$' "$repo/manifests/uv-tools.txt"
  grep -q '^yt-dlp\[default,curl-cffi,deno\]==2026.12.12 --with bgutil-ytdlp-pot-provider$' "$repo/manifests/uv-tools.txt"
}

@test "package installer has valid bash syntax" {
  run bash -n "$repo/scripts/install-packages.sh"
  [ "$status" -eq 0 ]
}

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/manifests.bats
# @description Bats tests for package and uv manifest deployment.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "package manifests are present" {
  [ -s "$repo/manifests/Brewfile" ]
  [ -s "$repo/manifests/Brewfile.mas" ]
  [ -s "$repo/manifests/Brewfile.vscode" ]
  [ -s "$repo/manifests/uv-tools.txt" ]
  [ -s "$repo/manifests/uv-tools.active.txt" ]
  [ -s "$repo/manifests/flatpak-apps.active.txt" ]
  [ -s "$repo/manifests/debian-packages.txt" ]
  [ -s "$repo/manifests/fedora-packages.txt" ]
  [ -s "$repo/manifests/arch-packages.txt" ]
  [ -s "$repo/manifests/alpine-packages.txt" ]
}

@test "Brewfile includes formulae and casks used by the workstation" {
  ! grep -q '^tap "libracoder/kiri"' "$repo/manifests/Brewfile"
  ! grep -q '^cask "libracoder/kiri/kiri"' "$repo/manifests/Brewfile"
  grep -q '^brew "mise"' "$repo/manifests/Brewfile"
  grep -q '^brew "libgit2"' "$repo/manifests/Brewfile"
  grep -q '^cask "comfy"' "$repo/manifests/Brewfile"
  grep -q '^cask "visual-studio-code"' "$repo/manifests/Brewfile"
  grep -q '^cask "deepseek-harness"' "$repo/manifests/Brewfile"
  grep -q '^cask "hermes-desktop"' "$repo/manifests/Brewfile"
  grep -q '^cask "ollama-app"' "$repo/manifests/Brewfile"
  grep -q '^cask "opencode-desktop"' "$repo/manifests/Brewfile"
}

@test "uv manifest pins versions and keeps yt-dlp updatable" {
  grep -q '^ansible==14.7.0$' "$repo/manifests/uv-tools.txt"
  grep -q '^yt-dlp\[default,curl-cffi,deno\]>=2026.12.12 --with bgutil-ytdlp-pot-provider$' "$repo/manifests/uv-tools.txt"
  ! grep -q '^yt-dlp.*==' "$repo/manifests/uv-tools.txt"
  grep -q '^thefuck==3.32 --python 3.11$' "$repo/manifests/uv-tools.txt"
}

@test "Linux manifests include shells and build tooling" {
  grep -q '^build-essential$' "$repo/manifests/debian-packages.txt"
  grep -q '^gcc$' "$repo/manifests/fedora-packages.txt"
  grep -q '^base-devel$' "$repo/manifests/arch-packages.txt"
  grep -q '^zsh$' "$repo/manifests/debian-packages.txt"
  grep -q '^zsh$' "$repo/manifests/fedora-packages.txt"
  grep -q '^zsh$' "$repo/manifests/arch-packages.txt"
  grep -q '^dfc$' "$repo/manifests/debian-packages.txt"
  grep -q '^dfc$' "$repo/manifests/fedora-packages.txt"
  grep -q '^dfc$' "$repo/manifests/arch-packages.txt"
  grep -q '^build-base$' "$repo/manifests/alpine-packages.txt"
  grep -q '^zsh$' "$repo/manifests/alpine-packages.txt"
  grep -q '^dfc$' "$repo/manifests/alpine-packages.txt"
}

@test "package installers have valid bash syntax" {
  run bash -n "$repo/scripts/install-system-packages.sh"
  [ "$status" -eq 0 ]
  run bash -n "$repo/scripts/install-uv-tools.sh"
  [ "$status" -eq 0 ]
}

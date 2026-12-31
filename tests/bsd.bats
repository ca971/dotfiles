#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/bsd.bats
# @description Bats checks for BSD platform support: detection, platform
#              modules, manifests and installer branches.
# @author      ca971
# @license     MIT
# @since       2026-12-23
# @see         docs/PLATFORMS.md, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════

setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
}

@test "BSD platform and distro detection maps the three kernels" {
  for pair in "freebsd14.1:freebsd" "openbsd7.6:openbsd" "netbsd10.0:netbsd"; do
    ostype="${pair%%:*}"
    expected="${pair##*:}"
    run zsh -fc "
      OSTYPE='$ostype'
      source '$repo/home/dot_config/zsh/core/00-platform.zsh' >/dev/null 2>&1
      _detect_platform
      _detect_distro
      print -r -- \"\$ZSH_PLATFORM|\$ZSH_DISTRO\"
    "
    [ "$status" -eq 0 ]
    [ "$output" = "$expected|$expected" ]
  done
}

@test "BSD package managers are detected from the command name" {
  stub=$(mktemp -d)
  for pair in "pkg:freebsd" "pkg_add:openbsd" "pkgin:netbsd"; do
    cmd="${pair%%:*}"
    platform="${pair##*:}"
    rm -f "$stub"/*
    printf '#!/bin/sh\n' > "$stub/$cmd"
    chmod +x "$stub/$cmd"
    run zsh -fc "
      OSTYPE='$platform'
      PATH='$stub'
      source '$repo/home/dot_config/zsh/core/00-platform.zsh' >/dev/null 2>&1
      _detect_platform
      _detect_pkg_manager
      print -r -- \"\$ZSH_PKG_MANAGER\"
    "
    [ "$status" -eq 0 ]
    [ "$output" = "$cmd" ]
  done
  rm -rf "$stub"
}

@test "BSD platform modules exist, parse and are guarded" {
  for platform in freebsd openbsd netbsd; do
    file="$repo/home/dot_config/zsh/platform/$platform.zsh"
    [ -f "$file" ]
    run zsh -n "$file"
    [ "$status" -eq 0 ]
    grep -Fq "\"\$ZSH_PLATFORM\" == \"$platform\"" "$file"
  done
  run zsh -fc '
    ZSH_PLATFORM=linux
    has() { return 1; }
    log_debug() { :; }
    source "'"$repo"'/home/dot_config/zsh/platform/freebsd.zsh"
    alias pkgup 2>/dev/null || print -r -- guarded
  '
  [ "$status" -eq 0 ]
  [ "$output" = "guarded" ]
}

@test "BSD manifests carry the shared baseline" {
  for manifest in freebsd openbsd netbsd; do
    [ -s "$repo/manifests/$manifest-packages.txt" ]
    [ -s "$repo/manifests/sources/$manifest-packages.txt" ]
    grep -q '^zsh$' "$repo/manifests/$manifest-packages.txt"
    grep -q '^git$' "$repo/manifests/$manifest-packages.txt"
    grep -q '^curl$' "$repo/manifests/$manifest-packages.txt"
    ! grep -q '^flatpak$' "$repo/manifests/$manifest-packages.txt"
  done
}

@test "BSD installer branches are wired" {
  run bash -n "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'install_bsd_prerequisites' "$repo/scripts/install-prerequisites.sh"
  grep -Fq 'FreeBSD | OpenBSD | NetBSD' "$repo/scripts/install-prerequisites.sh"
  grep -Fq 'pkg_add' "$repo/scripts/install-prerequisites.sh"
  grep -Fq 'pkgin' "$repo/scripts/install-prerequisites.sh"
  grep -Fq 'freebsd-packages.txt' "$repo/scripts/install-system-packages.sh"
  grep -Fq 'openbsd-packages.txt' "$repo/scripts/install-system-packages.sh"
  grep -Fq 'netbsd-packages.txt' "$repo/scripts/install-system-packages.sh"
  grep -Fq 'FreeBSD | OpenBSD | NetBSD' "$repo/install.sh"
  grep -Fq 'Darwin | Linux) ;;' "$repo/scripts/install-nix.sh"
}

@test "BSD bootstrap uses native packages, fallback builders and native wrappers" {
  grep -Fq 'install-bsd-fallback-tools.sh' "$repo/bootstrap.sh"
  grep -Fq 'chezmoi --source "$repo_dir" apply' "$repo/bootstrap.sh"
  grep -Fq 'run-chezmoi.sh' "$repo/justfile"
  grep -Fq 'run-python.sh' "$repo/justfile"
  grep -Fq 'chezmoi # @profiles' "$repo/manifests/sources/openbsd-packages.txt"
  grep -Fq 'just # @profiles' "$repo/manifests/sources/openbsd-packages.txt"
  grep -Fq 'go # @profiles' "$repo/manifests/sources/netbsd-packages.txt"
  grep -Fq 'rust # @profiles' "$repo/manifests/sources/netbsd-packages.txt"
}

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/flatpak.bats
# @description Bats tests for the Linux Flatpak application layer.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         scripts/install-flatpak-apps.sh, manifests/README.md
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-flatpak.XXXXXX")
  fakebin="$tmp/bin"
  log="$tmp/calls"
  state="$tmp/installed"
  mkdir -p "$fakebin"
  : > "$log"
  : > "$state"
  export LOG="$log" STATE="$state"

  unset DOTFILES_PROFILE DOTFILES_FEATURES
  unset DOTFILES_SKIP_PACKAGES DOTFILES_SKIP_NIX DOTFILES_SKIP_NIX_TRUST
  unset DOTFILES_SKIP_HERMES DOTFILES_SKIP_PCLOUD DOTFILES_SKIP_FLATPAK
  unset FAKE_OS

  cat > "$fakebin/uname" <<'EOF'
#!/bin/sh
printf '%s\n' "${FAKE_OS:-Linux}"
EOF

  cat > "$fakebin/flatpak" <<'EOF'
#!/usr/bin/env bash
printf 'flatpak %s\n' "$*" >> "$LOG"
case "${1:-}" in
  info)
    app="${!#}"
    grep -Fxq -- "$app" "$STATE"
    ;;
  install)
    app="${!#}"
    printf '%s\n' "$app" >> "$STATE"
    ;;
esac
EOF

  chmod +x "$fakebin/uname" "$fakebin/flatpak"
  export PATH="$fakebin:$PATH"
}

teardown() {
  rm -rf "$tmp"
}

@test "flatpak installer installs the active manifest per user and is idempotent" {
  apps_file="$repo/manifests/flatpak-apps.active.txt"
  apps=$(grep -Ev '^[[:space:]]*(#|$)' "$apps_file")
  [ -n "$apps" ]
  expected=$(printf '%s\n' "$apps" | wc -l | tr -d ' ')

  run bash "$repo/scripts/install-flatpak-apps.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'flatpak remote-add --if-not-exists --user flathub https://dl.flathub.org/repo/flathub.flatpakrepo' "$log"
  [ "$(grep -c '^flatpak install ' "$log")" -eq "$expected" ]
  [ "$(grep -c '^flatpak install --user --noninteractive -y flathub ' "$log")" -eq "$expected" ]
  diff -u <(printf '%s\n' "$apps" | sort) <(sort "$state")

  run bash "$repo/scripts/install-flatpak-apps.sh"
  [ "$status" -eq 0 ]
  [ "$(grep -c '^flatpak install ' "$log")" -eq "$expected" ]
}

@test "flatpak installer honors its skip gate and Linux-only guard" {
  run env DOTFILES_SKIP_FLATPAK=1 bash "$repo/scripts/install-flatpak-apps.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping Flatpak application installation"* ]]
  [ ! -s "$log" ]

  run env FAKE_OS=Darwin bash "$repo/scripts/install-flatpak-apps.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Flatpak applications are Linux-only"* ]]
  [ ! -s "$log" ]
}

@test "bootstrap and justfile wire the Flatpak installer" {
  grep -Fq 'scripts/install-flatpak-apps.sh' "$repo/bootstrap.sh"
  grep -Fq 'DOTFILES_SKIP_FLATPAK' "$repo/bootstrap.sh"
  grep -Fq 'scripts/install-flatpak-apps.sh' "$repo/justfile"
  grep -Fq 'install-flatpak-apps:' "$repo/justfile"
}

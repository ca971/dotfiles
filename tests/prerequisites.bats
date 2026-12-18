#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/prerequisites.bats
# @description Bats tests for prerequisite detection and bootstrap
#              delegation.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-prereq.XXXXXX")
  fakebin="$tmp/bin"
  log="$tmp/calls"
  mkdir -p "$fakebin"
  : > "$log"
  export LOG="$log"
  unset DOTFILES_PACKAGE_MANAGER

  cat > "$fakebin/uname" <<'EOF'
#!/bin/sh
printf '%s\n' "${FAKE_OS:-Darwin}"
EOF
  cat > "$fakebin/xcode-select" <<'EOF'
#!/bin/sh
printf 'xcode-select %s\n' "$*" >> "$LOG"
if [ "${1:-}" = "-p" ]; then
  printf '%s\n' '/Library/Developer/CommandLineTools'
fi
EOF
  cat > "$fakebin/brew" <<'EOF'
#!/bin/sh
printf 'brew %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/sudo" <<'EOF'
#!/bin/sh
printf 'sudo %s\n' "$*" >> "$LOG"
exec "$@"
EOF
  for manager in apt-get dnf pacman; do
    cat > "$fakebin/$manager" <<'EOF'
#!/bin/sh
printf '%s %s\n' "$(basename "$0")" "$*" >> "$LOG"
EOF
  done
  for command in git curl mise gcc g++ make; do
    cat > "$fakebin/$command" <<'EOF'
#!/bin/sh
printf '%s %s\n' "$(basename "$0")" "$*" >> "$LOG"
EOF
  done
  chmod +x "$fakebin"/*
  export PATH="$fakebin:$PATH"
}

teardown() {
  rm -rf "$tmp"
}

@test "macOS prerequisites use existing Xcode, Homebrew and mise without reinstalling" {
  export FAKE_OS=Darwin
  run bash "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'xcode-select -p' "$log"
  grep -Fq 'brew shellenv' "$log"
  ! grep -Fq 'brew install' "$log"
}

@test "Debian prerequisites install git, curl and build-essential with apt" {
  export FAKE_OS=Linux
  run bash "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'apt-get update -qq' "$log"
  grep -Fq 'apt-get install -y --no-install-recommends git curl ca-certificates build-essential sudo' "$log"
}

@test "Fedora prerequisites install git, curl and build tools with dnf" {
  export FAKE_OS=Linux
  export DOTFILES_PACKAGE_MANAGER=dnf
  run bash "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'dnf install -y git curl ca-certificates gcc gcc-c++ make sudo' "$log"
}

@test "Arch prerequisites install git, curl and base-devel with pacman" {
  export FAKE_OS=Linux
  export DOTFILES_PACKAGE_MANAGER=pacman
  run bash "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'pacman -Syu --noconfirm --needed git curl ca-certificates base-devel sudo' "$log"
}

@test "prerequisite installer and bootstrap scripts have valid syntax" {
  run bash -n "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  run sh -n "$repo/bootstrap.sh"
  [ "$status" -eq 0 ]
}

@test "bootstrap delegates prerequisite installation" {
  grep -Fq 'scripts/install-prerequisites.sh' "$repo/bootstrap.sh"
}

@test "install.sh uses the shared prerequisite installer" {
  grep -Fq 'scripts/install-prerequisites.sh' "$repo/install.sh"
}

@test "install.sh pins the prerequisite installer checksum" {
  expected=$(awk -F'"' '/^PREREQ_SHA256="/ {print $2}' "$repo/install.sh")
  [ -n "$expected" ]
  actual=$(python3 -c 'import hashlib, sys; print(hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest())' "$repo/scripts/install-prerequisites.sh")
  [ "$expected" = "$actual" ]
}

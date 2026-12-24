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
  unset DOTFILES_PROFILE DOTFILES_FEATURES
  unset DOTFILES_PROFILE_FILE
  unset DOTFILES_SKIP_PACKAGES DOTFILES_SKIP_NIX DOTFILES_SKIP_NIX_TRUST
  unset DOTFILES_SKIP_HERMES DOTFILES_SKIP_PCLOUD

  printf '# Active profile: minimal\n# Active features: core\n' > "$tmp/profile-minimal.toml"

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
  for manager in apt-get dnf pacman apk; do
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

@test "Alpine prerequisites install git, curl and build-base with apk" {
  export FAKE_OS=Linux
  export DOTFILES_PACKAGE_MANAGER=apk
  run bash "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'apk add --no-cache git curl ca-certificates build-base sudo bash' "$log"
}

@test "prerequisite installer and bootstrap scripts have valid syntax" {
  run bash -n "$repo/scripts/install-prerequisites.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'MISE_VERSION="${MISE_VERSION:-2026.12.12}"' "$repo/scripts/install-prerequisites.sh"
  run bash -n "$repo/scripts/install-nix.sh"
  [ "$status" -eq 0 ]
  run bash -n "$repo/scripts/install-nix-trust.sh"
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

@test "nix installation is gated to the workstation profile and pinned" {
  run env DOTFILES_PROFILE_FILE="$tmp/profile-minimal.toml" bash "$repo/scripts/install-nix.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"only for the workstation profile"* ]]

  run env DOTFILES_SKIP_NIX=1 bash "$repo/scripts/install-nix.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping Nix installation"* ]]

  grep -Fq 'NIX_INSTALLER_VERSION="v3.25.0"' "$repo/scripts/install-nix.sh"
  grep -Fq '275c0a23ecad306d7a27628c6668b9470d6db1d22220180d1b39cbfb0d8231ab' "$repo/scripts/install-nix.sh"
  grep -Fq '9aefa60fec47b94293e6553331074466afd75080df6d8ec7d897737e7c62376a' "$repo/scripts/install-nix.sh"
  grep -Fq '3feff37da1ddc2b08c814706b7e595aca661639a42b96643c7011a08fb3c376c' "$repo/scripts/install-nix.sh"
}

@test "nix trust configuration is gated to the workstation profile and can be skipped" {
  run env DOTFILES_PROFILE_FILE="$tmp/profile-minimal.toml" bash "$repo/scripts/install-nix-trust.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"only for the workstation profile"* ]]

  run env DOTFILES_SKIP_NIX_TRUST=1 bash "$repo/scripts/install-nix-trust.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping Nix trust configuration"* ]]

  grep -Fq 'NIX_DAEMON_SERVICE="${NIX_DAEMON_SERVICE:-systems.determinate.nix-daemon}"' \
    "$repo/scripts/install-nix-trust.sh"
  grep -Fq 'trusted-users = root' "$repo/scripts/install-nix-trust.sh"
}

@test "hermes agent installation requires the ai feature and is pinned" {
  run env DOTFILES_PROFILE_FILE="$tmp/profile-minimal.toml" bash "$repo/scripts/install-hermes-agent.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"requires the ai feature"* ]]

  run env DOTFILES_SKIP_HERMES=1 bash "$repo/scripts/install-hermes-agent.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping Hermes Agent installation"* ]]

  run bash -n "$repo/scripts/install-hermes-agent.sh"
  [ "$status" -eq 0 ]

  grep -Fq 'HERMES_AGENT_VERSION="v1.0.7"' "$repo/scripts/install-hermes-agent.sh"
  grep -Fq 'HERMES_AGENT_COMMIT="364f6582025d4c9c85690e1030924699f175b02d"' "$repo/scripts/install-hermes-agent.sh"
  grep -Fq 'HERMES_INSTALLER_SHA256="4ce214a9ab9b862c1c950f2fa7fc5cb7d8da4e62fae82e3f775e82ce8ed0265c"' "$repo/scripts/install-hermes-agent.sh"
}

#!/usr/bin/env bats
# ═══════════════════════════════════════════════════════════════════════════
# @file        tests/packages.bats
# @description Bats tests for platform package-manager commands.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         justfile, tests/helpers.bash
# ═══════════════════════════════════════════════════════════════════════════


setup() {
  repo=$(CDPATH='' cd -- "$BATS_TEST_DIRNAME/.." && pwd)
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-v3-packages.XXXXXX")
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
  printf '# Active profile: server\n# Active features: core\n' > "$tmp/profile-server.toml"

  cat > "$fakebin/uname" <<'EOF'
#!/bin/sh
printf '%s\n' "${FAKE_OS:-Darwin}"
EOF
  cat > "$fakebin/brew" <<'EOF'
#!/bin/sh
printf 'brew %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/mas" <<'EOF'
#!/bin/sh
printf 'mas %s\n' "$*" >> "$LOG"
if [ "${1:-}" = "list" ]; then
  printf '%s\n' '123 Test App'
fi
EOF
  cat > "$fakebin/code" <<'EOF'
#!/bin/sh
printf 'code %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/uv" <<'EOF'
#!/bin/sh
printf 'uv %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/apt-get" <<'EOF'
#!/bin/sh
printf 'apt-get %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/dnf" <<'EOF'
#!/bin/sh
printf 'dnf %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/pacman" <<'EOF'
#!/bin/sh
printf 'pacman %s\n' "$*" >> "$LOG"
EOF
  cat > "$fakebin/sudo" <<'EOF'
#!/bin/sh
exec "$@"
EOF
  chmod +x "$fakebin"/*
  export PATH="$fakebin:$PATH"
}

teardown() {
  rm -rf "$tmp"
}

@test "macOS system packages call Brew, mas and VS Code manifests" {
  export FAKE_OS=Darwin
  run bash "$repo/scripts/install-system-packages.sh"
  [ "$status" -eq 0 ]
  grep -Fq "brew bundle --file $repo/manifests/Brewfile" "$log"
  grep -Fq "brew bundle --file $repo/manifests/Brewfile.mas" "$log"
  grep -Fq "brew bundle --file $repo/manifests/Brewfile.vscode" "$log"
}

@test "Debian/Ubuntu packages use the apt manifest" {
  export FAKE_OS=Linux
  run bash "$repo/scripts/install-system-packages.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'apt-get update -qq' "$log"
  grep -Fq 'apt-get install -y --no-install-recommends build-essential' "$log"
}

@test "Fedora packages use the dnf manifest" {
  export FAKE_OS=Linux
  export DOTFILES_PACKAGE_MANAGER=dnf
  run bash "$repo/scripts/install-system-packages.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'dnf install -y gcc' "$log"
}

@test "Arch packages use the pacman manifest" {
  export FAKE_OS=Linux
  export DOTFILES_PACKAGE_MANAGER=pacman
  run bash "$repo/scripts/install-system-packages.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'pacman -Syu --noconfirm --needed base-devel' "$log"
}

@test "uv tools are installed from the pinned manifest" {
  run bash "$repo/scripts/install-uv-tools.sh"
  [ "$status" -eq 0 ]
  grep -Fq 'uv tool install --force ansible==14.7.0' "$log"
  grep -Fq 'uv tool install --force yt-dlp[default,curl-cffi,deno]>=2026.12.12 --with bgutil-ytdlp-pot-provider' "$log"
}

@test "pCloud Desktop installation is optional and pinned" {
  run env DOTFILES_SKIP_PCLOUD=1 bash "$repo/scripts/install-pcloud-desktop.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"Skipping pCloud Desktop installation"* ]]

  run bash -n "$repo/scripts/install-pcloud-desktop.sh"
  [ "$status" -eq 0 ]

  grep -Fq 'PCLOUD_VERSION="4.3.6"' "$repo/scripts/install-pcloud-desktop.sh"
  grep -Fq 'PCLOUD_PUBLIC_CODE="XZai7BJZYR9cij17WxYaz0UGka8WVukTqsg7"' "$repo/scripts/install-pcloud-desktop.sh"
  grep -Fq 'PCLOUD_SHA256="82f570baa8b3ddf64ad16e000367d85feebb9e489434d3bc4934688a6a5ded9b"' "$repo/scripts/install-pcloud-desktop.sh"
}

@test "pCloud Desktop installation is gated to the workstation profile" {
  export FAKE_OS=Darwin
  run env DOTFILES_PROFILE_FILE="$tmp/profile-minimal.toml" bash "$repo/scripts/install-pcloud-desktop.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"only for the workstation profile"* ]]
  run env DOTFILES_PROFILE_FILE="$tmp/profile-server.toml" bash "$repo/scripts/install-pcloud-desktop.sh"
  [ "$status" -eq 0 ]
  [[ "$output" == *"only for the workstation profile"* ]]
}

@test "topgrade restarts Ollama before the model sync" {
  grep -Fq '"05b - Restart Ollama" = "~/dev/src/github.com/ca971/dotfiles/bin/restart-ollama.sh"' "$repo/home/dot_config/topgrade.toml"
  run bash -n "$repo/bin/restart-ollama.sh"
  [ "$status" -eq 0 ]
}

@test "topgrade updates Mason tools headlessly" {
  grep -Fq '"08 - Mason tools update"' "$repo/home/dot_config/topgrade.toml"
  grep -Fq "MasonToolsUpdateSync" "$repo/home/dot_config/topgrade.toml"
  grep -Fq -- '--headless' "$repo/home/dot_config/topgrade.toml"
}

@test "pnpm permissions are migrated and only Determinate Nix self-upgrade remains" {
  grep -Fq 'globalPackagesConfig:' "$repo/home/dot_config/pnpm/config.yaml"
  grep -Fq 'build: true' "$repo/home/dot_config/pnpm/config.yaml"
  grep -Fq '"nix"' "$repo/home/dot_config/topgrade.toml"
  grep -Fq '"07 - Nix (auto mise à niveau)"' "$repo/home/dot_config/topgrade.toml"
  grep -Fq 'determinate-nixd upgrade' "$repo/home/dot_config/topgrade.toml"
}

@test "topgrade updates Hermes Agent and its plugins" {
  grep -Fq '"03 - Hermes update" = "hermes update --yes && hermes plugins update --yes"' \
    "$repo/home/dot_config/topgrade.toml"
  grep -Fq 'HERMES_AGENT_VERSION="v1.1.2"' "$repo/scripts/install-hermes-agent.sh"
  grep -Fq 'HERMES_AGENT_COMMIT="d8778557d325ba4ad5c7da02ec9717c7e7b72e66"' "$repo/scripts/install-hermes-agent.sh"
  grep -Fq 'HERMES_INSTALLER_SHA256="3ed57075cda8a8301b3f39347852db0dbaad6fdd9c2f3c92c8719fd7b93cb084"' "$repo/scripts/install-hermes-agent.sh"
  grep -Fq 'remote set-url origin "https://github.com/NousResearch/hermes-agent.git"' "$repo/scripts/install-hermes-agent.sh"
}

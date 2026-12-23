#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-nix.sh
# @description Install Determinate Nix for the workstation profile using a
#              pinned, checksum-verified installer release.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         bootstrap.sh, docs/PACKAGE-OWNERSHIP.md, justfile
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: Nix is installed as a development-shell host only. It remains a
# separate layer from mise, Homebrew and the platform package managers.
#
# NOTE: Set DOTFILES_SKIP_NIX=1 to skip this step. The installer itself pins
# the associated Nix version through its release version.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=profile-helper.sh
source "$repo_dir/scripts/profile-helper.sh"

# Determinate Nix Installer v3.25.0; each installer release pins its supported
# Determinate Nix version. Keep these hashes in sync with the release assets.
NIX_INSTALLER_VERSION="v3.25.0"
NIX_INSTALLER_RELEASE_URL="https://github.com/DeterminateSystems/nix-installer/releases/download/${NIX_INSTALLER_VERSION}"

NIX_INSTALLER_SHA256_AARCH64_DARWIN="275c0a23ecad306d7a27628c6668b9470d6db1d22220180d1b39cbfb0d8231ab"
NIX_INSTALLER_SHA256_AARCH64_LINUX="9aefa60fec47b94293e6553331074466afd75080df6d8ec7d897737e7c62376a"
NIX_INSTALLER_SHA256_X86_64_LINUX="3feff37da1ddc2b08c814706b7e595aca661639a42b96643c7011a08fb3c376c"

_nix_installer_tmpdir=""

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install-nix: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "${_nix_installer_tmpdir:-}" ]; then
    rm -rf -- "$_nix_installer_tmpdir"
  fi
}

sha256_file() {
  if has_command sha256sum; then
    sha256sum "$1" | awk '{print $1}'
  elif has_command shasum; then
    shasum -a 256 "$1" | awk '{print $1}'
  elif has_command openssl; then
    openssl dgst -sha256 "$1" | awk '{print $NF}'
  else
    return 1
  fi
}

main() {
  if [ "${DOTFILES_SKIP_NIX:-0}" = "1" ]; then
    log 'Skipping Nix installation (DOTFILES_SKIP_NIX=1)'
    return 0
  fi

  case "$(uname -s)" in
    Darwin | Linux) ;;
    *)
      log "Nix installation is only supported on macOS and Linux (got $(uname -s)); skipping"
      return 0
      ;;
  esac

  local profile
  profile=$(dotfiles_active_profile)
  if [ "$profile" != "workstation" ]; then
    log "Active profile is '${profile:-unknown}'; Nix installation is only for the workstation profile"
    return 0
  fi

  if has_command nix || [ -x /nix/var/nix/profiles/default/bin/nix ]; then
    log 'Nix is already installed'
    return 0
  fi

  local os arch platform asset expected_sha
  os=$(uname -s)
  arch=$(uname -m)

  # Detect Apple Silicon even when bootstrap runs under Rosetta.
  if [ "$os" = Darwin ] && [ "$arch" = x86_64 ] &&
    [ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" = "1" ]; then
    arch=arm64
  fi

  platform="${os}-${arch}"
  case "$platform" in
    Darwin-arm64 | Darwin-aarch64)
      asset='nix-installer-aarch64-darwin'
      expected_sha="$NIX_INSTALLER_SHA256_AARCH64_DARWIN"
      ;;
    Linux-x86_64 | Linux-amd64)
      asset='nix-installer-x86_64-linux'
      expected_sha="$NIX_INSTALLER_SHA256_X86_64_LINUX"
      ;;
    Linux-aarch64 | Linux-arm64)
      asset='nix-installer-aarch64-linux'
      expected_sha="$NIX_INSTALLER_SHA256_AARCH64_LINUX"
      ;;
    Darwin-x86_64)
      log 'Determinate Nix Installer has no x86_64-darwin build; skipping Nix installation'
      return 0
      ;;
    *)
      fail "unsupported platform for Nix installation: $platform"
      ;;
  esac

  if [ "$os" = Linux ] && [ ! -d /run/systemd/system ]; then
    log 'systemd is not available; skipping Nix installation (use --init none manually if root-only Nix is acceptable)'
    return 0
  fi

  if ! has_command curl; then
    fail 'curl is required to download the Nix installer.'
  fi

  local installer actual_sha
  _nix_installer_tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-nix-installer.XXXXXX") ||
    fail 'unable to create a temporary directory'
  trap cleanup EXIT
  installer="${_nix_installer_tmpdir}/nix-installer"

  log "Downloading Determinate Nix Installer ${NIX_INSTALLER_VERSION} (${asset})"
  curl -fsSL --proto '=https' --tlsv1.2 \
    "${NIX_INSTALLER_RELEASE_URL}/${asset}" -o "$installer" ||
    fail "unable to download the Nix installer (${asset})"

  actual_sha=$(sha256_file "$installer") ||
    fail 'no SHA-256 utility available to verify the Nix installer.'
  if [ "$actual_sha" != "$expected_sha" ]; then
    fail "Nix installer checksum mismatch: expected $expected_sha, got $actual_sha"
  fi

  chmod 700 "$installer"
  log "Installing Determinate Nix (installer ${NIX_INSTALLER_VERSION})"
  NIX_INSTALLER_DIAGNOSTIC_ENDPOINT="" "$installer" install --no-confirm ||
    fail 'Nix installation failed'

  if [ ! -x /nix/var/nix/profiles/default/bin/nix ]; then
    fail 'Nix installation completed but the nix binary is missing'
  fi

  log 'Determinate Nix installed; start a new shell to load the Nix environment'
}

main "$@"

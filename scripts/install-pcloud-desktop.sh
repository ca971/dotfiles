#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-pcloud-desktop.sh
# @description Install pCloud Desktop on macOS from the signed upstream
#              package, pinned by release version and SHA-256.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         bootstrap.sh, docs/PACKAGE-OWNERSHIP.md, justfile
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: pCloud has no maintained official Homebrew cask. The upstream pkg
# link is resolved through pCloud's public-link API, then verified against a
# pinned SHA-256 before installation.
#
# NOTE: Set DOTFILES_SKIP_PCLOUD=1 to skip this step. DOTFILES_SKIP_PACKAGES=1
# also skips it, matching the other package-installation phases.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

PCLOUD_VERSION="4.3.6"
PCLOUD_PUBLIC_CODE="XZai7BJZYR9cij17WxYaz0UGka8WVukTqsg7"
PCLOUD_SHA256="82f570baa8b3ddf64ad16e000367d85feebb9e489434d3bc4934688a6a5ded9b"
PCLOUD_APP="/Applications/pCloud Drive.app"

_pcloud_tmpdir=""

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install-pcloud: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "${_pcloud_tmpdir:-}" ]; then
    rm -rf -- "$_pcloud_tmpdir"
  fi
}

active_profile() {
  if [ -n "${DOTFILES_PROFILE:-}" ]; then
    printf '%s\n' "$DOTFILES_PROFILE"
    return 0
  fi

  sed -n 's/^active = "\([^"]*\)".*/\1/p' "$repo_dir/definitions/profiles.toml" | head -n 1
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
  if [ "${DOTFILES_SKIP_PCLOUD:-0}" = "1" ]; then
    log 'Skipping pCloud Desktop installation (DOTFILES_SKIP_PCLOUD=1)'
    return 0
  fi

  if [ "${DOTFILES_SKIP_PACKAGES:-0}" = "1" ]; then
    log 'Skipping pCloud Desktop installation (DOTFILES_SKIP_PACKAGES=1)'
    return 0
  fi

  local profile
  profile=$(active_profile)
  if [ "$profile" != "workstation" ]; then
    log "Active profile is '${profile:-unknown}'; pCloud Desktop installation is only for the workstation profile"
    return 0
  fi

  if [ "$(uname -s)" != "Darwin" ]; then
    log 'pCloud Desktop installation is macOS-only; skipping'
    return 0
  fi

  if [ -d "$PCLOUD_APP" ]; then
    log 'pCloud Desktop is already installed'
    return 0
  fi

  if ! has_command curl; then
    fail 'curl is required to download the pCloud Desktop package.'
  fi

  local metadata host path download_url package_file actual_sha installer
  metadata=$(curl -fsSL --proto '=https' --tlsv1.2 \
    "https://api.pcloud.com/getpublinkdownload?code=${PCLOUD_PUBLIC_CODE}" |
    tr -d '\n\r\t ') ||
    fail 'unable to resolve the pCloud Desktop package URL'
  host=$(printf '%s' "$metadata" | sed -n 's/.*"hosts":\["\([^"]*\)".*/\1/p')
  path=$(printf '%s' "$metadata" |
    sed -n 's/.*"path":"\([^"]*\)".*/\1/p' |
    sed 's#\\/#/#g; s#\\u0025#%#g')
  if [ -z "$host" ] || [ -z "$path" ]; then
    fail 'unable to parse the pCloud Desktop package URL'
  fi
  download_url="https://${host}${path}"

  _pcloud_tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-pcloud.XXXXXX") ||
    fail 'unable to create a temporary directory'
  trap cleanup EXIT
  package_file="${_pcloud_tmpdir}/pCloud Drive ${PCLOUD_VERSION} UNIVERSAL.pkg"

  log "Downloading pCloud Desktop ${PCLOUD_VERSION}"
  curl -fsSL --proto '=https' --tlsv1.2 "$download_url" -o "$package_file" ||
    fail 'unable to download the pCloud Desktop package'

  actual_sha=$(sha256_file "$package_file") ||
    fail 'no SHA-256 utility available to verify the pCloud Desktop package.'
  if [ "$actual_sha" != "$PCLOUD_SHA256" ]; then
    fail "pCloud Desktop package checksum mismatch: expected $PCLOUD_SHA256, got $actual_sha"
  fi

  installer=/usr/sbin/installer
  if [ ! -x "$installer" ]; then
    fail 'the macOS installer utility is unavailable'
  fi

  log "Installing pCloud Desktop ${PCLOUD_VERSION}"
  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    "$installer" -pkg "$package_file" -target /
  else
    has_command sudo || fail 'root or sudo is required to install pCloud Desktop.'
    sudo "$installer" -pkg "$package_file" -target /
  fi

  if [ ! -d "$PCLOUD_APP" ]; then
    fail 'pCloud Desktop installation completed but the app is missing'
  fi

  log 'pCloud Desktop installed'
}

main "$@"

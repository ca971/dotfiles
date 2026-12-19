#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-hermes-agent.sh
# @description Install Hermes Agent when the ai feature is active using its
#              release-pinned upstream bootstrap and a verified installer.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         bootstrap.sh, docs/PACKAGE-OWNERSHIP.md, justfile
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: Hermes Agent is not available in mise. Its upstream installer owns a
# Python checkout, interpreter and product build, so bootstrap runs it
# separately when the AI CLI stack is selected.
#
# NOTE: Set DOTFILES_SKIP_HERMES=1 to skip this step. DOTFILES_SKIP_PACKAGES=1
# also skips it, matching the other package-installation phases.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

HERMES_AGENT_VERSION="v1.0.7"
HERMES_AGENT_COMMIT="364f6582025d4c9c85690e1030924699f175b02d"
HERMES_INSTALLER_URL="https://raw.githubusercontent.com/NousResearch/hermes-agent/${HERMES_AGENT_VERSION}/scripts/install.sh"
HERMES_INSTALLER_SHA256="4ce214a9ab9b862c1c950f2fa7fc5cb7d8da4e62fae82e3f775e82ce8ed0265c"

_hermes_tmpdir=""

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install-hermes: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "${_hermes_tmpdir:-}" ]; then
    rm -rf -- "$_hermes_tmpdir"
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

active_features() {
  if command -v python3 >/dev/null 2>&1 &&
    python3 -c 'import tomllib' >/dev/null 2>&1; then
    python3 "$repo_dir/scripts/generate.py" --print-features
  elif has_command mise; then
    mise exec -- python3 "$repo_dir/scripts/generate.py" --print-features
  else
    fail 'python3 or mise is required to resolve the active features.'
  fi
}

main() {
  if [ "${DOTFILES_SKIP_HERMES:-0}" = "1" ]; then
    log 'Skipping Hermes Agent installation (DOTFILES_SKIP_HERMES=1)'
    return 0
  fi

  if [ "${DOTFILES_SKIP_PACKAGES:-0}" = "1" ]; then
    log 'Skipping Hermes Agent installation (DOTFILES_SKIP_PACKAGES=1)'
    return 0
  fi

  local features
  features=$(active_features) ||
    fail 'unable to resolve the active toolchain features.'
  case " ${features} " in
    *" ai "*)
      ;;
    *)
      log "Active features are '${features:-none}'; Hermes Agent installation requires the ai feature"
      return 0
      ;;
  esac

  if has_command hermes; then
    log 'Hermes Agent is already installed'
    return 0
  fi

  if ! has_command curl; then
    fail 'curl is required to download the Hermes Agent installer.'
  fi

  local installer actual_sha
  _hermes_tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-hermes-installer.XXXXXX") ||
    fail 'unable to create a temporary directory'
  trap cleanup EXIT
  installer="${_hermes_tmpdir}/install.sh"

  log "Downloading Hermes Agent installer ${HERMES_AGENT_VERSION}"
  curl -fsSL --proto '=https' --tlsv1.2 "$HERMES_INSTALLER_URL" -o "$installer" ||
    fail 'unable to download the Hermes Agent installer'

  actual_sha=$(sha256_file "$installer") ||
    fail 'no SHA-256 utility available to verify the Hermes Agent installer.'
  if [ "$actual_sha" != "$HERMES_INSTALLER_SHA256" ]; then
    fail "Hermes Agent installer checksum mismatch: expected $HERMES_INSTALLER_SHA256, got $actual_sha"
  fi

  chmod 700 "$installer"
  log "Installing Hermes Agent ${HERMES_AGENT_VERSION} (commit ${HERMES_AGENT_COMMIT})"
  bash "$installer" \
    --commit "$HERMES_AGENT_COMMIT" \
    --non-interactive \
    --no-gateway-service ||
    fail 'Hermes Agent installation failed'

  if has_command hermes; then
    log 'Hermes Agent installed'
  else
    log "Hermes Agent installed; open a new shell to use 'hermes'"
  fi
}

main "$@"

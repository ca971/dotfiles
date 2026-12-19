#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-nix-trust.sh
# @description Add the invoking user to Nix trusted-users on macOS, restart
#              Determinate Nix, and verify the effective configuration.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         scripts/install-nix.sh, bootstrap.sh, justfile
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: This is macOS-specific and follows the Determinate Nix service layout.
# The change is idempotent and backs up /etc/nix/nix.custom.conf before editing.
#
# NOTE: Set DOTFILES_SKIP_NIX_TRUST=1 to skip this step.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

NIX_CUSTOM_CONFIG="${NIX_CUSTOM_CONFIG:-/etc/nix/nix.custom.conf}"
NIX_DAEMON_SERVICE="${NIX_DAEMON_SERVICE:-systems.determinate.nix-daemon}"

_nix_trust_tmpdir=""

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install-nix-trust: %s\n' "$*" >&2
  exit 1
}

cleanup() {
  if [ -n "${_nix_trust_tmpdir:-}" ]; then
    rm -rf -- "$_nix_trust_tmpdir"
  fi
}

active_profile() {
  if [ -n "${DOTFILES_PROFILE:-}" ]; then
    printf '%s\n' "$DOTFILES_PROFILE"
    return 0
  fi

  sed -n 's/^active = "\([^"]*\)".*/\1/p' "$repo_dir/definitions/profiles.toml" | head -n 1
}

nix_binary() {
  if [ -n "${NIX_BIN:-}" ]; then
    printf '%s\n' "$NIX_BIN"
  elif has_command nix; then
    command -v nix
  elif [ -x /nix/var/nix/profiles/default/bin/nix ]; then
    printf '%s\n' /nix/var/nix/profiles/default/bin/nix
  else
    return 1
  fi
}

is_trusted_user() {
  local nix_bin="$1"
  local user="$2"

  "$nix_bin" config show 2>/dev/null | awk -v user="$user" '
    /^trusted-users[[:space:]]*=/ {
      line = $0
      sub(/^[^=]*=/, "", line)
      count = split(line, users, /[[:space:]]+/)
      for (i = 1; i <= count; i++) {
        if (users[i] == user) found = 1
      }
    }
    END { exit(found ? 0 : 1) }
  '
}

main() {
  if [ "${DOTFILES_SKIP_NIX_TRUST:-0}" = "1" ]; then
    log 'Skipping Nix trust configuration (DOTFILES_SKIP_NIX_TRUST=1)'
    return 0
  fi

  if [ "$(uname -s)" != "Darwin" ]; then
    log 'Nix trust configuration is macOS-only; skipping'
    return 0
  fi

  local profile
  profile=$(active_profile)
  if [ "$profile" != "workstation" ]; then
    log "Active profile is '${profile:-unknown}'; Nix trust configuration is only for the workstation profile"
    return 0
  fi

  local nix_bin target_user
  nix_bin=$(nix_binary) || {
    log 'Nix is not installed; skipping trust configuration'
    return 0
  }
  target_user="${NIX_TRUSTED_USER:-${SUDO_USER:-$(id -un)}}"
  if [ -z "$target_user" ]; then
    fail 'unable to determine the user to trust'
  fi

  if is_trusted_user "$nix_bin" "$target_user"; then
    log "Nix user '${target_user}' is already trusted"
    return 0
  fi

  if [ ! -f "$NIX_CUSTOM_CONFIG" ]; then
    fail "missing Nix custom configuration: $NIX_CUSTOM_CONFIG"
  fi

  local generated
  _nix_trust_tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-nix-trust.XXXXXX") ||
    fail 'unable to create a temporary directory'
  trap cleanup EXIT
  generated="${_nix_trust_tmpdir}/nix.custom.conf"

  sudo awk -v user="$target_user" '
    /^trusted-users[[:space:]]*=/ {
      found = 1
      line = $0
      sub(/^[^=]*=/, "", line)
      count = split(line, users, /[[:space:]]+/)
      present = 0
      for (i = 1; i <= count; i++) {
        if (users[i] == user) present = 1
      }
      if (!present) $0 = $0 " " user
    }
    { print }
    END {
      if (!found) {
        print ""
        print "trusted-users = root " user
      }
    }
  ' "$NIX_CUSTOM_CONFIG" | tee "$generated" >/dev/null ||
    fail "unable to prepare $NIX_CUSTOM_CONFIG"

  if ! sudo cmp -s "$NIX_CUSTOM_CONFIG" "$generated"; then
    local backup
    backup="${NIX_CUSTOM_CONFIG}.bak.$(date -u +%Y%m%dT%H%M%SZ)"
    log "Backing up $NIX_CUSTOM_CONFIG to $backup"
    sudo cp -p "$NIX_CUSTOM_CONFIG" "$backup" ||
      fail "unable to back up $NIX_CUSTOM_CONFIG"
    log "Adding '${target_user}' to trusted-users"
    sudo install -m 0644 "$generated" "$NIX_CUSTOM_CONFIG" ||
      fail "unable to update $NIX_CUSTOM_CONFIG"
  fi

  log 'Restarting Determinate Nix daemon'
  sudo launchctl kickstart -k "system/${NIX_DAEMON_SERVICE}" ||
    fail 'unable to restart the Determinate Nix daemon'

  for _ in {1..20}; do
    if is_trusted_user "$nix_bin" "$target_user"; then
      log "Nix user '${target_user}' is now trusted"
      return 0
    fi
    sleep 0.5
  done

  fail "Nix user '${target_user}' is not trusted after daemon restart"
}

main "$@"

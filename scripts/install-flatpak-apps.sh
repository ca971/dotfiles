#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-flatpak-apps.sh
# @description Install the active host profile's Flatpak applications per user
#              from Flathub.
# @author      ca971
# @license     MIT
# @since       2026-12-19
# @see         manifests/README.md, bootstrap.sh, justfile
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: Flatpak is the Linux GUI application layer, separate from the native
# package manager. The generated active manifest is empty for minimal/server.
# Applications are installed per-user, so no sudo is required for this phase.
#
# NOTE: Set DOTFILES_SKIP_FLATPAK=1 to skip this phase independently.
# DOTFILES_SKIP_PACKAGES=1 also skips it, matching the other package phases.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
manifest="${DOTFILES_FLATPAK_MANIFEST:-$repo_dir/manifests/flatpak-apps.active.txt}"
flatpak_remote="${DOTFILES_FLATPAK_REMOTE:-flathub}"
flatpak_repo_url="${DOTFILES_FLATPAK_REPO_URL:-https://dl.flathub.org/repo/flathub.flatpakrepo}"

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install-flatpak-apps: %s\n' "$*" >&2
  exit 1
}

main() {
  if [ "${DOTFILES_SKIP_FLATPAK:-0}" = "1" ]; then
    log 'Skipping Flatpak application installation (DOTFILES_SKIP_FLATPAK=1)'
    return 0
  fi

  if [ "${DOTFILES_SKIP_PACKAGES:-0}" = "1" ]; then
    log 'Skipping Flatpak application installation (DOTFILES_SKIP_PACKAGES=1)'
    return 0
  fi

  if [ "$(uname -s)" != "Linux" ]; then
    log 'Flatpak applications are Linux-only; skipping'
    return 0
  fi

  if [ ! -f "$manifest" ]; then
    fail "missing active Flatpak manifest: $manifest"
  fi

  local -a apps=()
  local line
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [ -n "$line" ] || continue
    apps+=("$line")
  done <"$manifest"

  if [ "${#apps[@]}" -eq 0 ]; then
    log 'No Flatpak applications selected for this host profile; skipping'
    return 0
  fi

  if ! has_command flatpak; then
    fail 'flatpak is required; install the workstation native packages first.'
  fi

  flatpak remote-add --if-not-exists --user "$flatpak_remote" "$flatpak_repo_url"

  local app installed=0 already=0
  for app in "${apps[@]}"; do
    if flatpak info --user "$app" >/dev/null 2>&1; then
      already=$((already + 1))
      continue
    fi
    log "Installing Flatpak application: $app"
    flatpak install --user --noninteractive -y "$flatpak_remote" "$app"
    installed=$((installed + 1))
  done

  log "Flatpak applications ready ($installed installed, $already already installed)"
}

main "$@"

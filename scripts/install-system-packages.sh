#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-system-packages.sh
# @description Install the platform package manifests with Homebrew, the
#              detected Linux package manager or the BSD package manager.
# @author      ca971
# @license     MIT
# @since       2026-12-17
# @see         manifests/README.md, README.md
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════
#
# WARNING: This script modifies system packages and may require root or sudo.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

has_command() {
  command -v "$1" >/dev/null 2>&1
}

manifest_has_entries() {
  awk '
    /^[[:space:]]*($|#)/ { next }
    { found = 1; exit }
    END { exit(found ? 0 : 1) }
  ' "$1"
}

# ═══════════════════════════════════════════════════════════════════════════
# MACOS INSTALLATION
# ═══════════════════════════════════════════════════════════════════════════

if [[ "$(uname -s)" == "Darwin" ]]; then
  if ! has_command brew; then
    printf '%s\n' 'install-system-packages: Homebrew is required on macOS.' >&2
    exit 1
  fi

  brew bundle --file "$repo_dir/manifests/Brewfile"

  if [[ -f "$repo_dir/manifests/Brewfile.mas" ]] &&
    manifest_has_entries "$repo_dir/manifests/Brewfile.mas"; then
    if has_command mas && [[ -n "$(mas list 2>/dev/null)" ]]; then
      brew bundle --file "$repo_dir/manifests/Brewfile.mas"
    else
      printf '%s\n' 'install-system-packages: skipping Mac App Store apps (mas not signed in).' >&2
    fi
  fi

  if [[ -f "$repo_dir/manifests/Brewfile.vscode" ]] &&
    manifest_has_entries "$repo_dir/manifests/Brewfile.vscode"; then
    vscode_bin="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
    if has_command code; then
      brew bundle --file "$repo_dir/manifests/Brewfile.vscode"
    elif [[ -x "$vscode_bin" ]]; then
      PATH="$(dirname "$vscode_bin"):$PATH" brew bundle --file "$repo_dir/manifests/Brewfile.vscode"
    else
      printf '%s\n' 'install-system-packages: skipping VS Code extensions (code CLI not found).' >&2
    fi
  fi
  exit 0
fi

os_name="$(uname -s)"
case "$os_name" in
  Linux) ;;
  FreeBSD) package_manager=pkg ;;
  OpenBSD) package_manager=pkg_add ;;
  NetBSD)
    if has_command pkgin; then
      package_manager=pkgin
    else
      package_manager=pkg_add
    fi
    ;;
  *)
    printf '%s\n' 'install-system-packages: unsupported operating system.' >&2
    exit 1
    ;;
esac

# ═══════════════════════════════════════════════════════════════════════════
# PACKAGE MANAGER AND MANIFEST RESOLUTION
# ═══════════════════════════════════════════════════════════════════════════

if [[ "$os_name" == "Linux" ]]; then
  package_manager="${DOTFILES_PACKAGE_MANAGER:-}"
  if [[ -z "$package_manager" ]]; then
    if has_command apt-get; then
      package_manager=apt
    elif has_command dnf; then
      package_manager=dnf
    elif has_command pacman; then
      package_manager=pacman
    else
      printf '%s\n' 'install-system-packages: no supported package manager found.' >&2
      exit 1
    fi
  fi
fi

if [[ "$os_name" == "Linux" ]]; then
  case "$package_manager" in
    apt) manifest="$repo_dir/manifests/debian-packages.txt" ;;
    dnf) manifest="$repo_dir/manifests/fedora-packages.txt" ;;
    pacman) manifest="$repo_dir/manifests/arch-packages.txt" ;;
    *)
      printf 'install-system-packages: unsupported package manager: %s\n' "$package_manager" >&2
      exit 1
      ;;
  esac
else
  # BSD manifests are selected by kernel: NetBSD falls back to pkg_add when
  # pkgin is missing, but must still use its own manifest.
  case "$os_name" in
    FreeBSD) manifest="$repo_dir/manifests/freebsd-packages.txt" ;;
    OpenBSD) manifest="$repo_dir/manifests/openbsd-packages.txt" ;;
    NetBSD) manifest="$repo_dir/manifests/netbsd-packages.txt" ;;
  esac
fi

if [[ ! -f "$manifest" ]]; then
  printf 'install-system-packages: missing manifest: %s\n' "$manifest" >&2
  exit 1
fi

# ═══════════════════════════════════════════════════════════════════════════
# MANIFEST PARSING
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: Inline `#` comments and surrounding whitespace are stripped from each
# manifest line before the package list is built.

packages=()
while IFS= read -r package; do
  package="${package%%#*}"
  package="${package#"${package%%[![:space:]]*}"}"
  package="${package%"${package##*[![:space:]]}"}"
  [[ -n "$package" ]] || continue
  packages+=("$package")
done <"$manifest"

if [[ ${#packages[@]} -eq 0 ]]; then
  printf 'install-system-packages: empty package manifest: %s\n' "$manifest" >&2
  exit 1
fi

# ═══════════════════════════════════════════════════════════════════════════
# INSTALLATION
# ═══════════════════════════════════════════════════════════════════════════

if [[ "${EUID:-$(id -u)}" -eq 0 ]]; then
  SUDO=()
elif has_command sudo; then
  SUDO=(sudo)
elif has_command doas; then
  SUDO=(doas)
else
  printf '%s\n' 'install-system-packages: root, sudo or doas is required for system packages.' >&2
  exit 1
fi

case "$package_manager" in
  apt)
    "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get update -qq
    "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${packages[@]}"
    ;;
  dnf)
    "${SUDO[@]}" dnf install -y "${packages[@]}"
    ;;
  pacman)
    "${SUDO[@]}" pacman -Syu --noconfirm --needed "${packages[@]}"
    ;;
  pkg)
    "${SUDO[@]}" pkg install -y "${packages[@]}"
    ;;
  pkg_add)
    if [[ "$os_name" == "NetBSD" ]]; then
      "${SUDO[@]}" pkg_add -I -u "${packages[@]}"
    else
      "${SUDO[@]}" pkg_add -I "${packages[@]}"
    fi
    if [[ "$os_name" == "OpenBSD" ]] && ! command -v python3 >/dev/null 2>&1; then
      # OpenBSD package versions move quickly; resolve the current python-3.x
      # package from the repository index instead of pinning a stale version.
      pkgname="$(pkg_info -Q python 2>/dev/null | grep -E '^python-3\.' | tail -1 || true)"
      if [[ -n "$pkgname" ]]; then
        "${SUDO[@]}" pkg_add -I "$pkgname"
      fi
    fi
    ;;
  pkgin)
    "${SUDO[@]}" pkgin -y update >/dev/null 2>&1 || true
    "${SUDO[@]}" pkgin -y install "${packages[@]}"
    ;;
esac

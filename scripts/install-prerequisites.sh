#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        scripts/install-prerequisites.sh
# @description Install the minimal OS prerequisites required before the
#              repository toolchain.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         bootstrap.sh, README.md
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════
#
# WARNING: Installing prerequisites may request administrator privileges or
# open an interactive Xcode or Homebrew prompt.
#
# NOTE: This script installs only the minimum needed to run bootstrap.sh. The
# full workstation package set is applied later by install-system-packages.sh.

set -euo pipefail

has_command() {
  command -v "$1" >/dev/null 2>&1
}

log() {
  printf '==> %s\n' "$*"
}

fail() {
  printf 'install-prerequisites: %s\n' "$*" >&2
  exit 1
}

# ═══════════════════════════════════════════════════════════════════════════
# MACOS PREREQUISITES
# ═══════════════════════════════════════════════════════════════════════════

install_xcode_clt() {
  if xcode-select -p >/dev/null 2>&1; then
    return 0
  fi
  if ! has_command xcode-select; then
    fail 'xcode-select is required to install the Xcode Command Line Tools.'
  fi

  log 'Installing Xcode Command Line Tools (a macOS dialog may open)'
  xcode-select --install >/dev/null 2>&1 || true
  printf '%s\n' 'Waiting for the Xcode Command Line Tools installation to finish...' >&2

  waited=0
  wait_limit="${DOTFILES_XCODE_WAIT_SECONDS:-1800}"
  while ! xcode-select -p >/dev/null 2>&1; do
    sleep 5
    waited=$((waited + 5))
    if [ "$waited" -ge "$wait_limit" ]; then
      fail 'Xcode Command Line Tools are still not installed; finish the installation and rerun.'
    fi
  done
}

ensure_homebrew() {
  local brew_bin=""
  if has_command brew; then
    brew_bin=$(command -v brew)
  elif [ -x /opt/homebrew/bin/brew ]; then
    brew_bin=/opt/homebrew/bin/brew
  elif [ -x /usr/local/bin/brew ]; then
    brew_bin=/usr/local/bin/brew
  fi

  if [ -z "$brew_bin" ]; then
    log 'Installing Homebrew'
    if ! has_command curl; then
      fail 'curl is required to install Homebrew.'
    fi
    NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [ -x /opt/homebrew/bin/brew ]; then
      brew_bin=/opt/homebrew/bin/brew
    elif [ -x /usr/local/bin/brew ]; then
      brew_bin=/usr/local/bin/brew
    fi
  fi

  if [ -z "$brew_bin" ]; then
    fail 'Homebrew is unavailable after installation.'
  fi

  eval "$("$brew_bin" shellenv)"
}

ensure_brew_tool() {
  if ! has_command "$1"; then
    log "Installing $1 with Homebrew"
    brew install "$1"
  fi
}

# ═══════════════════════════════════════════════════════════════════════════
# LINUX PREREQUISITES
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: Set DOTFILES_PACKAGE_MANAGER=apt|dnf|pacman|apk to bypass OS detection.

install_linux_prerequisites() {
  local package_manager="${DOTFILES_PACKAGE_MANAGER:-}"
  local sudo_cmd=""
  local -a packages

  if [ -z "$package_manager" ]; then
    if has_command apt-get; then
      package_manager=apt
    elif has_command dnf; then
      package_manager=dnf
    elif has_command pacman; then
      package_manager=pacman
    elif has_command apk; then
      package_manager=apk
    else
      fail 'no supported package manager found (apt, dnf, pacman or apk).'
    fi
  fi

  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    sudo_cmd=""
  elif has_command sudo; then
    sudo_cmd="sudo"
  else
    fail 'root or sudo is required to install the Linux prerequisites.'
  fi

  run_privileged() {
    if [ -n "$sudo_cmd" ]; then
      sudo "$@"
    else
      "$@"
    fi
  }

  case "$package_manager" in
    apt)
      packages=(git curl ca-certificates build-essential sudo)
      run_privileged env DEBIAN_FRONTEND=noninteractive apt-get update -qq
      run_privileged env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${packages[@]}"
      ;;
    dnf)
      packages=(git curl ca-certificates gcc gcc-c++ make sudo)
      run_privileged dnf install -y "${packages[@]}"
      ;;
    pacman)
      packages=(git curl ca-certificates base-devel sudo)
      run_privileged pacman -Syu --noconfirm --needed "${packages[@]}"
      ;;
    apk)
      packages=(git curl ca-certificates build-base sudo bash)
      run_privileged apk add --no-cache "${packages[@]}"
      # Alpine has no prebuilt Python: the source build needs these headers
      # before the repository toolchain is installed.
      run_privileged apk add --no-cache openssl-dev libffi-dev zlib-dev \
        readline-dev sqlite-dev xz-dev bzip2-dev ncurses-dev yaml-dev pcre2-dev
      ;;
    *)
      fail "unsupported package manager: $package_manager"
      ;;
  esac

  for cmd in git curl gcc g++ make; do
    has_command "$cmd" || fail "required command is still unavailable: $cmd"
  done

  if ! has_command mise; then
    log 'Installing mise'
    # The v5 lockfile and its dependency sidecars require mise 2026.12.12;
    # do not let the installer's release-age policy pick an older release.
    curl -fsSL https://mise.run | MISE_VERSION="${MISE_VERSION:-2026.12.12}" sh
    export PATH="$HOME/.local/bin:$PATH"
    has_command mise || fail 'mise is unavailable after installation.'
  fi
}

# ═══════════════════════════════════════════════════════════════════════════
# BSD PREREQUISITES (FreeBSD pkg, OpenBSD pkg_add, NetBSD pkgin)
# ═══════════════════════════════════════════════════════════════════════════

install_bsd_prerequisites() {
  local package_manager sudo_cmd=""
  local -a packages

  case "$(uname -s)" in
    FreeBSD) package_manager=pkg ;;
    OpenBSD) package_manager=pkg_add ;;
    NetBSD)
      if has_command pkgin; then
        package_manager=pkgin
      else
        package_manager=pkg_add
      fi
      ;;
    *) fail "unsupported BSD: $(uname -s)" ;;
  esac

  if [ "${EUID:-$(id -u)}" -eq 0 ]; then
    sudo_cmd=""
  elif has_command sudo; then
    sudo_cmd="sudo"
  elif has_command doas; then
    sudo_cmd="doas"
  else
    fail 'root, sudo or doas is required to install the BSD prerequisites.'
  fi

  run_privileged() {
    if [ -n "$sudo_cmd" ]; then
      "$sudo_cmd" "$@"
    else
      "$@"
    fi
  }

  case "$package_manager" in
    pkg)
      packages=(git curl ca_root_nss)
      run_privileged pkg install -y "${packages[@]}"
      ;;
    pkg_add)
      packages=(git curl)
      run_privileged pkg_add -I "${packages[@]}"
      ;;
    pkgin)
      packages=(git curl)
      run_privileged pkgin -y install "${packages[@]}"
      ;;
  esac

  for cmd in git curl; do
    has_command "$cmd" || fail "required command is still unavailable: $cmd"
  done

  if ! has_command mise; then
    log 'Installing mise'
    case "$package_manager" in
      pkg) run_privileged pkg install -y mise ;;
      pkg_add) run_privileged pkg_add -I mise ;;
      pkgin) run_privileged pkgin -y install mise ;;
    esac
    has_command mise || fail 'mise is unavailable after installation; install it from ports/pkgsrc or build it from source.'
  fi
}

# ═══════════════════════════════════════════════════════════════════════════
# ENTRY POINT
# ═══════════════════════════════════════════════════════════════════════════

case "$(uname -s)" in
  Darwin)
    install_xcode_clt
    ensure_homebrew
    ensure_brew_tool git
    ensure_brew_tool curl
    ensure_brew_tool mise
    ;;
  Linux)
    install_linux_prerequisites
    ;;
  FreeBSD | OpenBSD | NetBSD)
    install_bsd_prerequisites
    ;;
  *)
    fail "unsupported operating system: $(uname -s)"
    ;;
esac

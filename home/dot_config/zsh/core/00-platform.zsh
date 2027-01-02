#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        home/dot_config/zsh/core/00-platform.zsh
# @description Platform, distribution, terminal, and session detection for
#              the zsh configuration.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# MODULE DEFINITION
# ═══════════════════════════════════════════════════════════════════════════
#
# NOTE: This module runs before history and options configuration. It defines
# only detection helpers and platform state.

# ═══════════════════════════════════════════════════════════════════════════
# ENVIRONMENT AND STATE
# ═══════════════════════════════════════════════════════════════════════════

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"

typeset -g ZSH_PLATFORM="unknown"
typeset -g ZSH_DISTRO="unknown"
typeset -g ZSH_ARCH="unknown"
typeset -g ZSH_PKG_MANAGER="unknown"
typeset -g ZSH_TERMINAL="unknown"
typeset -gi ZSH_IS_SSH=0
typeset -gi ZSH_IS_CONTAINER=0
typeset -gi ZSH_IS_ROOT=0

# ═══════════════════════════════════════════════════════════════════════════
# HELPER FUNCTIONS
# ═══════════════════════════════════════════════════════════════════════════

function has() {
  (( ${+commands[$1]} ))
}

function has_any() {
  local tool
  for tool in "$@"; do
    (( ${+commands[$tool]} )) && return 0
  done
  return 1
}

# Compatibility shims for ported v1 platform/performance modules.
_dotfiles_log() {
  local fmt="$1"
  shift
  if (( $# )); then
    printf -- "$fmt\n" "$@" >&2
  else
    print -u2 -r -- "$fmt"
  fi
}
log_debug() { :; }
log_info() { :; }
log_success() { :; }
log_step() { :; }
log_section() { :; }
log_warn() { _dotfiles_log "$@"; }
log_error() { _dotfiles_log "$@"; }

# @description Source shell initialization code from a cache keyed by the
#              command path and its modification time.
# @param       cache  Cache file path.
# @param       binary Command path used for invalidation.
# @param       ...    Command and arguments that emit shell code.
_dotfiles_cached_init() {
  local cache="$1" binary="$2"
  shift 2
  local stamp="${cache}.stamp"
  local needs_refresh=0
  [[ -s "$cache" ]] || needs_refresh=1
  [[ "$binary" -nt "$cache" ]] && needs_refresh=1
  # No redirection inside $(<file): adding one disables zsh's fork-free file
  # read and costs ~4 ms per call (nine caches per shell).
  if [[ -r "$stamp" ]]; then
    [[ "$(<"$stamp")" != "$binary" ]] && needs_refresh=1
  else
    needs_refresh=1
  fi

  if (( needs_refresh )); then
    local temporary="${cache}.tmp.$$"
    if "$@" >| "$temporary" 2>/dev/null; then
      mv -f -- "$temporary" "$cache" || {
        rm -f -- "$temporary"
        return 1
      }
      print -r -- "$binary" >| "$stamp" || return 1
      # Compile the freshly generated cache: the isolated benchmark cache
      # has no zlogin pass to do it, and .zwc loads measurably faster.
      zcompile "$cache" 2>/dev/null || true
    else
      rm -f -- "$temporary"
      return 1
    fi
  fi

  source "$cache"
}

# ═══════════════════════════════════════════════════════════════════════════
# DETECTION HELPERS
# ═══════════════════════════════════════════════════════════════════════════

_detect_platform() {
  local kernel
  # zsh sets OSTYPE (e.g. darwin27.2.0, linux-gnu) without a subprocess.
  kernel="${OSTYPE:-$(uname -s 2>/dev/null)}"

  case "${kernel:l}" in
    darwin*) ZSH_PLATFORM="darwin" ;;
    linux*)
      if [[ -f /proc/version ]] && grep -qi 'microsoft\|wsl' /proc/version 2>/dev/null; then
        ZSH_PLATFORM="wsl"
      else
        ZSH_PLATFORM="linux"
      fi
      ;;
    freebsd*) ZSH_PLATFORM="freebsd" ;;
    openbsd*) ZSH_PLATFORM="openbsd" ;;
    netbsd*) ZSH_PLATFORM="netbsd" ;;
    *) ZSH_PLATFORM="unknown" ;;
  esac
}

_detect_distro() {
  case "$ZSH_PLATFORM" in
    darwin) ZSH_DISTRO="macos" ;;
    freebsd | openbsd | netbsd) ZSH_DISTRO="$ZSH_PLATFORM" ;;
    linux|wsl)
      if [[ -f /etc/os-release ]]; then
        local id
        id=$(source /etc/os-release 2>/dev/null && print -r -- "${ID:-unknown}")
        ZSH_DISTRO="${id:l}"
      elif command -v lsb_release >/dev/null 2>&1; then
        ZSH_DISTRO="$(lsb_release -si 2>/dev/null | tr '[:upper:]' '[:lower:]')"
      elif [[ -f /etc/arch-release ]]; then
        ZSH_DISTRO="arch"
      elif [[ -f /etc/debian_version ]]; then
        ZSH_DISTRO="debian"
      elif [[ -f /etc/fedora-release ]]; then
        ZSH_DISTRO="fedora"
      elif [[ -f /etc/redhat-release ]]; then
        ZSH_DISTRO="rhel"
      else
        ZSH_DISTRO="unknown"
      fi
      ;;
  esac
}

_detect_arch() {
  # CPUTYPE is a zsh builtin parameter (arm64 on Apple Silicon, x86_64, ...).
  ZSH_ARCH="${CPUTYPE:-$(uname -m 2>/dev/null || print -r -- unknown)}"
  case "$ZSH_ARCH" in
    aarch64 | arm64) ZSH_ARCH="arm64" ;;
    x86_64) ZSH_ARCH="x86_64" ;;
  esac
}

_detect_pkg_manager() {
  if command -v brew >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="brew"
  elif command -v nix-env >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="nix"
  elif command -v pacman >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="pacman"
  elif command -v apt >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="apt"
  elif command -v dnf >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="dnf"
  elif command -v zypper >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="zypper"
  elif command -v apk >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="apk"
  elif command -v xbps-install >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="xbps"
  elif command -v pkg >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="pkg"      # FreeBSD
  elif command -v pkg_add >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="pkg_add"  # OpenBSD
  elif command -v pkgin >/dev/null 2>&1; then
    ZSH_PKG_MANAGER="pkgin"    # NetBSD (pkgsrc)
  fi
}

_detect_terminal() {
  if [[ -n "${GHOSTTY_RESOURCES_DIR:-}" ]]; then
    ZSH_TERMINAL="ghostty"
  elif [[ -n "${WEZTERM_EXECUTABLE:-}" ]] || [[ "${TERM_PROGRAM:-}" == "WezTerm" ]]; then
    ZSH_TERMINAL="wezterm"
  elif [[ "${TERM:-}" == "xterm-kitty" ]] || [[ -n "${KITTY_PID:-}" ]]; then
    ZSH_TERMINAL="kitty"
  elif [[ "${TERM_PROGRAM:-}" == "iTerm.app" ]]; then
    ZSH_TERMINAL="iterm"
  elif [[ -n "${ALACRITTY_SOCKET:-}" ]] || [[ "${TERM_PROGRAM:-}" == "Alacritty" ]]; then
    ZSH_TERMINAL="alacritty"
  elif [[ "${TERM_PROGRAM:-}" == "Apple_Terminal" ]]; then
    ZSH_TERMINAL="apple-terminal"
  elif [[ "${TERM_PROGRAM:-}" == "vscode" ]] || [[ -n "${VSCODE_INJECTION:-}" ]]; then
    ZSH_TERMINAL="vscode"
  elif [[ -n "${WT_SESSION:-}" ]]; then
    ZSH_TERMINAL="windows-terminal"
  elif [[ "${TERM_PROGRAM:-}" == "tmux" ]] || [[ -n "${TMUX:-}" ]]; then
    ZSH_TERMINAL="tmux"
  elif [[ -n "${TERM_PROGRAM:-}" ]]; then
    ZSH_TERMINAL="${TERM_PROGRAM:l}"
  fi
}

_detect_context() {
  if [[ -n "${SSH_CONNECTION:-}" ]] || [[ -n "${SSH_CLIENT:-}" ]] || [[ -n "${SSH_TTY:-}" ]]; then
    ZSH_IS_SSH=1
  fi
  if [[ -f /.dockerenv ]] || [[ -f /run/.containerenv ]]; then
    ZSH_IS_CONTAINER=1
  elif [[ -r /proc/1/cgroup ]] && \
    grep -q 'docker\|lxc\|containerd\|podman' /proc/1/cgroup 2>/dev/null; then
    ZSH_IS_CONTAINER=1
  fi
  if (( EUID == 0 )); then
    ZSH_IS_ROOT=1
  fi
}

# ═══════════════════════════════════════════════════════════════════════════
# INITIALIZATION
# ═══════════════════════════════════════════════════════════════════════════

_detect_platform
_detect_distro
_detect_arch
_detect_pkg_manager
_detect_terminal
_detect_context

export ZSH_PLATFORM ZSH_DISTRO ZSH_ARCH ZSH_PKG_MANAGER ZSH_TERMINAL
export ZSH_IS_SSH ZSH_IS_CONTAINER ZSH_IS_ROOT

export ZSH_DATA_DIR="${ZSH_DATA_DIR:-${XDG_DATA_HOME}/zsh}"
export ZSH_CACHE_DIR="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}"
export ZSH_STATE_DIR="${ZSH_STATE_DIR:-${XDG_STATE_HOME}/zsh}"
if zmodload -F zsh/files b:zf_mkdir 2>/dev/null; then
  zf_mkdir -p \
    "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_BIN_HOME" \
    "$ZSH_DATA_DIR" "$ZSH_CACHE_DIR" "$ZSH_STATE_DIR" \
    "${XDG_STATE_HOME}/less" "${XDG_STATE_HOME}/node" "${XDG_STATE_HOME}/python" \
    "${XDG_DATA_HOME}/wget" 2>/dev/null
else
  command mkdir -p \
    "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$XDG_BIN_HOME" \
    "$ZSH_DATA_DIR" "$ZSH_CACHE_DIR" "$ZSH_STATE_DIR" \
    "${XDG_STATE_HOME}/less" "${XDG_STATE_HOME}/node" "${XDG_STATE_HOME}/python" \
    "${XDG_DATA_HOME}/wget" 2>/dev/null
fi

#!/usr/bin/env zsh
# shellcheck disable=SC1071
# Platform and shell-specific directories used by the core modules.

if [[ -z "${ZSH_PLATFORM:-}" ]]; then
  case "$OSTYPE" in
    darwin*) ZSH_PLATFORM=darwin ;;
    linux*)
      if [[ -n "${WSL_DISTRO_NAME:-}" ]] || grep -qi microsoft /proc/version 2>/dev/null; then
        ZSH_PLATFORM=wsl
      else
        ZSH_PLATFORM=linux
      fi
      ;;
    *) ZSH_PLATFORM="${OSTYPE%%-*}" ;;
  esac
fi
export ZSH_PLATFORM

if (( EUID == 0 )); then
  typeset -gi ZSH_IS_ROOT=1
else
  typeset -gi ZSH_IS_ROOT=0
fi

export ZSH_DATA_DIR="${ZSH_DATA_DIR:-${XDG_DATA_HOME}/zsh}"
export ZSH_CACHE_DIR="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}"
export ZSH_STATE_DIR="${ZSH_STATE_DIR:-${XDG_STATE_HOME}/zsh}"
mkdir -p "$ZSH_DATA_DIR" "$ZSH_CACHE_DIR" "$ZSH_STATE_DIR" 2>/dev/null

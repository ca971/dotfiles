#!/usr/bin/env bash
# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/bash/.bash_profile
# @description Bash login profile that delegates to the shared Bash
#              configuration.
# @author      ca971
# @license     MIT
# @since       2025-07-15
# @see         shells/shared/env.sh
# ═══════════════════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════════════════
# DOTFILES_DIR — ROOT OF THE DOTFILES REPOSITORY
# ═══════════════════════════════════════════════════════════════════════════

# @description  Resolve dotfiles root from this file's real location
if [[ -z "${DOTFILES_DIR:-}" ]]; then
    _this_file="${BASH_SOURCE[0]}"
    if [[ -L "$_this_file" ]]; then
        _this_file="$(readlink -f "$_this_file" 2> /dev/null || readlink "$_this_file")"
    fi
    _bash_dir="$(cd "$(dirname "$_this_file")" && pwd)"
    _shells_dir="$(cd "${_bash_dir}/.." && pwd)"
    DOTFILES_DIR="$(cd "${_shells_dir}/.." && pwd)"
    export DOTFILES_DIR
    unset _this_file _bash_dir _shells_dir
fi

# ═══════════════════════════════════════════════════════════════════════════
# XDG BASE DIRECTORIES
# ═══════════════════════════════════════════════════════════════════════════

export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-${HOME}/.cache}"
export XDG_STATE_HOME="${XDG_STATE_HOME:-${HOME}/.local/state}"
export XDG_BIN_HOME="${XDG_BIN_HOME:-${HOME}/.local/bin}"

# ═══════════════════════════════════════════════════════════════════════════
# PATH
# ═══════════════════════════════════════════════════════════════════════════

_add_to_path() {
    case ":${PATH}:" in
        *:"$1":*) ;;
        *) export PATH="$1:${PATH}" ;;
    esac
}

_add_to_path "${XDG_BIN_HOME}"
_add_to_path "${HOME}/bin"

# -- Homebrew (macOS)
if [[ -x "/opt/homebrew/bin/brew" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x "/usr/local/bin/brew" ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
elif [[ -d "/home/linuxbrew/.linuxbrew" ]]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

unset -f _add_to_path

# ═══════════════════════════════════════════════════════════════════════════
# SOURCE .BASHRC FOR INTERACTIVE SHELLS
# ═══════════════════════════════════════════════════════════════════════════

if [[ -f "${DOTFILES_DIR}/shells/bash/.bashrc" ]]; then
    source "${DOTFILES_DIR}/shells/bash/.bashrc"
fi

# Non-interactive login shells (scripts, ssh host command) must also receive
# the generated environment and the normalized PATH.
if [[ $- != *i* ]]; then
    if [[ -r "${DOTFILES_DIR}/shells/shared/env.sh" ]]; then
        source "${DOTFILES_DIR}/shells/shared/env.sh"
    fi
    if [[ -r "${DOTFILES_DIR}/shells/shared/path.sh" ]]; then
        source "${DOTFILES_DIR}/shells/shared/path.sh"
        declare -F _dotfiles_path_rebuild > /dev/null && _dotfiles_path_rebuild
    fi
fi

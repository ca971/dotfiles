#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/brew.zsh
# @description Zsh integration for Homebrew.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════


[[ -n "${_ZSH_TOOLS_BREW_LOADED:-}" ]] && return 0

readonly _ZSH_TOOLS_BREW_LOADED=1

(( $+commands[brew] )) || return 0

log_debug "Configuring brew"


log_debug "brew configured"

#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/gum.zsh
# @description Zsh integration for gum.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_GUM_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_GUM_LOADED=1
(( $+commands[gum] )) || return 0
log_debug "Configuring gum"


log_debug "gum configured"

#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/curlie.zsh
# @description Zsh integration for curlie.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_CURLIE_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_CURLIE_LOADED=1
(( $+commands[curlie] )) || return 0
log_debug "Configuring curlie"


log_debug "curlie configured"

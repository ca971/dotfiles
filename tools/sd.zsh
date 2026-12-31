#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/sd.zsh
# @description Zsh integration for sd.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_SD_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_SD_LOADED=1
(( $+commands[sd] )) || return 0
log_debug "Configuring sd"


log_debug "sd configured"

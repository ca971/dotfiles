#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/ouch.zsh
# @description Zsh integration for ouch.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_OUCH_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_OUCH_LOADED=1
(( $+commands[ouch] )) || return 0
log_debug "Configuring ouch"


log_debug "ouch configured"

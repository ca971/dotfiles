#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/xh.zsh
# @description Zsh integration for xh.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_XH_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_XH_LOADED=1
(( $+commands[xh] )) || return 0
log_debug "Configuring xh"


log_debug "xh configured"

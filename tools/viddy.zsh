#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/viddy.zsh
# @description Zsh integration for viddy.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_VIDDY_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_VIDDY_LOADED=1
(( $+commands[viddy] )) || return 0
log_debug "Configuring viddy"


log_debug "viddy configured"

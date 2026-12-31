#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/k9s.zsh
# @description Zsh integration for k9s.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_K9S_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_K9S_LOADED=1
(( $+commands[k9s] )) || return 0
log_debug "Configuring k9s"


log_debug "k9s configured"

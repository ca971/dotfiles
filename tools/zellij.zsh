#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/zellij.zsh
# @description Zsh integration for Zellij.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_ZELLIJ_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_ZELLIJ_LOADED=1
(( $+commands[zellij] )) || return 0
log_debug "Configuring zellij"


log_debug "zellij configured"

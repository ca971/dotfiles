#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/bandwhich.zsh
# @description Zsh integration for bandwhich.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_BANDWHICH_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_BANDWHICH_LOADED=1
(( $+commands[bandwhich] )) || return 0
log_debug "Configuring bandwhich"


log_debug "bandwhich configured"

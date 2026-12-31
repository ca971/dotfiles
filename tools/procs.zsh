#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/procs.zsh
# @description Zsh integration for procs.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_PROCS_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_PROCS_LOADED=1
(( $+commands[procs] )) || return 0
log_debug "Configuring procs"


log_debug "procs configured"

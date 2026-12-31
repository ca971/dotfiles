#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/lnav.zsh
# @description Zsh integration for lnav.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_LNAV_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_LNAV_LOADED=1
(( $+commands[lnav] )) || return 0
log_debug "Configuring lnav"


function lnav-sys() { lnav /var/log/system.log 2>/dev/null || lnav /var/log/syslog 2>/dev/null; }

log_debug "lnav configured"

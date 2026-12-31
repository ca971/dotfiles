#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/broot.zsh
# @description Zsh integration for broot.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_BROOT_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_BROOT_LOADED=1
(( $+commands[broot] )) || return 0
log_debug "Configuring broot"


local _broot_launcher="${XDG_CONFIG_HOME:-${HOME}/.config}/broot/launcher/bash/br"
[[ -f "$_broot_launcher" ]] && source "$_broot_launcher"

log_debug "broot configured"

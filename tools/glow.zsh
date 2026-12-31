#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/glow.zsh
# @description Zsh integration for glow.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_GLOW_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_GLOW_LOADED=1
(( $+commands[glow] )) || return 0
log_debug "Configuring glow"


function readme() { local f; f=$(find . -maxdepth 1 -iname "readme*" | head -1); [[ -n "$f" ]] && glow "$f" || log_warn "No README found"; }

log_debug "glow configured"

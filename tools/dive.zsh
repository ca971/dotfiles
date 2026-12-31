#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/dive.zsh
# @description Zsh integration for dive.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DIVE_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DIVE_LOADED=1
(( $+commands[dive] )) || return 0
log_debug "Configuring dive"


function dive-fzf() {
  local img; img=$(docker images --format '{{.Repository}}:{{.Tag}}' 2>/dev/null | fzf --header='Select image')
  [[ -n "$img" ]] && dive "$img"
}

log_debug "dive configured"

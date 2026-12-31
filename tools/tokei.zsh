#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/tokei.zsh
# @description Zsh integration for tokei.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_TOKEI_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_TOKEI_LOADED=1
(( $+commands[tokei] )) || return 0
log_debug "Configuring tokei"


log_debug "tokei configured"

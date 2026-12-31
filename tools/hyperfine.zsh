#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/hyperfine.zsh
# @description Zsh integration for hyperfine.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_HYPERFINE_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_HYPERFINE_LOADED=1
(( $+commands[hyperfine] )) || return 0
log_debug "Configuring hyperfine"


log_debug "hyperfine configured"

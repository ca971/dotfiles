#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/delta.zsh
# @description Zsh integration for delta.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DELTA_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DELTA_LOADED=1
(( $+commands[delta] )) || return 0
log_debug "Configuring delta"


function gdelta() { git diff "$@" | delta --side-by-side; }
function ddiff()  { delta "$1" "$2"; }
function dshow()  { git show "${1:-HEAD}" | delta --side-by-side; }

log_debug "delta configured"

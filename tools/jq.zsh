#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/jq.zsh
# @description Zsh integration for jq.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_JQ_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_JQ_LOADED=1
(( $+commands[jq] )) || return 0
log_debug "Configuring jq"


function jqfzf() { jq -r 'paths(scalars) | join(".")' "$1" | fzf --preview="jq '.{1}' $1" --header='Select JSON path'; }
function jqurl() { curl -sSL "$1" | jq "${2:-.}"; }

log_debug "jq configured"

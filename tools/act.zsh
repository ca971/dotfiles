#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/act.zsh
# @description Zsh integration for the act workflow runner.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_ACT_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_ACT_LOADED=1
(( $+commands[act] )) || return 0
log_debug "Configuring act"
function act-fzf() { (( $+commands[fzf] )) && { local w=$(find .github/workflows -name "*.yml" -o -name "*.yaml" 2>/dev/null | fzf --header='Workflow' --preview='bat --color=always {} 2>/dev/null'); [[ -n "$w" ]] && act -W "$w"; } || act; }
log_debug "act configured"

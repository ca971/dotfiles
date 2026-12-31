#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/helm.zsh
# @description Zsh integration for Helm.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_HELM_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_HELM_LOADED=1
(( $+commands[helm] )) || return 0
log_debug "Configuring helm"
function helm-fzf() { (( $+commands[fzf] )) && helm list --all-namespaces -o json 2>/dev/null | jq -r '.[] | "\(.name)\t\(.namespace)\t\(.status)\t\(.chart)"' | fzf --header='Helm releases' --delimiter='\t' || helm list; }
log_debug "helm configured"

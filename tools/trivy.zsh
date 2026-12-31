#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/trivy.zsh
# @description Zsh integration for Trivy.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_TRIVY_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_TRIVY_LOADED=1
(( $+commands[trivy] )) || return 0
log_debug "Configuring trivy"
function trivy-scan() { local img; (( $+commands[fzf] )) && img=$(docker images --format '{{.Repository}}:{{.Tag}}' 2>/dev/null | fzf --header='Scan image') || { docker images; printf "Image: "; read -r img; }; [[ -n "$img" ]] && trivy image "$img"; }
log_debug "trivy configured"

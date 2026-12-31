#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/terraform.zsh
# @description Zsh integration for Terraform.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_TERRAFORM_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_TERRAFORM_LOADED=1
(( $+commands[terraform] )) || (( $+commands[tofu] )) || return 0
log_debug "Configuring terraform"
(( $+commands[tofu] )) && (( ! $+commands[terraform] )) && alias terraform="tofu"
function tf-ws() { (( $+commands[fzf] )) && terraform workspace list | sed 's/^[* ]*//' | fzf --header='Workspace' | xargs terraform workspace select || terraform workspace list; }
log_debug "terraform configured"

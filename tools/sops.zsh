#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/sops.zsh
# @description Zsh integration for SOPS.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_SOPS_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_SOPS_LOADED=1
(( $+commands[sops] )) || return 0
log_debug "Configuring sops"
function sops-edit()    { sops "${1:?Usage: sops-edit <file>}"; }
function sops-encrypt() { sops --encrypt --in-place "${1:?File?}"; }
function sops-decrypt() { sops --decrypt "${1:?File?}"; }
log_debug "sops configured"

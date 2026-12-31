#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/ansible.zsh
# @description Zsh integration for Ansible.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_ANSIBLE_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_ANSIBLE_LOADED=1
(( $+commands[ansible] )) || return 0
log_debug "Configuring ansible"
log_debug "ansible configured"

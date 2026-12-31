#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/fastfetch.zsh
# @description Zsh integration for fastfetch.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_FASTFETCH_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_FASTFETCH_LOADED=1

(( $+commands[fastfetch] )) || return 0
log_debug "Configuring fastfetch"


function sysinfo-full() { fastfetch --show-errors --multithreading true; }
function sysinfo-json() { fastfetch --format json 2>/dev/null; }
function hwinfo()       { fastfetch --structure CPU:GPU:Memory:Disk:Battery --logo none; }
function shellinfo()    { fastfetch --structure Title:OS:Kernel:Shell:Terminal:TerminalFont --logo none; }

log_debug "fastfetch configured"

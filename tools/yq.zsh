#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/yq.zsh
# @description Zsh integration for yq.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_YQ_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_YQ_LOADED=1
(( $+commands[yq] )) || return 0
log_debug "Configuring yq"


function yaml2json() { yq -o json "${1:?Usage: yaml2json <file>}"; }
function json2yaml() { yq -P "${1:?Usage: json2yaml <file>}"; }
function toml2json() { yq -o json -p toml "${1:?Usage: toml2json <file>}"; }

log_debug "yq configured"

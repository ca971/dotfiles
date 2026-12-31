#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/difftastic.zsh
# @description Zsh integration for difftastic.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_DIFFTASTIC_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_DIFFTASTIC_LOADED=1
(( $+commands[difft] )) || return 0
log_debug "Configuring difftastic"


function gdft() { GIT_EXTERNAL_DIFF=difft git diff "$@"; }
function gdft-staged() { GIT_EXTERNAL_DIFF=difft git diff --staged "$@"; }

log_debug "difftastic configured"

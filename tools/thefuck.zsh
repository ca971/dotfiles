#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/thefuck.zsh
# @description Zsh integration for thefuck.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_THEFUCK_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_THEFUCK_LOADED=1

(( $+commands[thefuck] )) || return 0
log_debug "Configuring thefuck (lazy)"


# Lazy init — thefuck eval is slow (~300ms)
function fuck() {
  unfunction fuck 2>/dev/null
  eval "$(thefuck --alias)"
  fuck "$@"
}

log_debug "thefuck configured"

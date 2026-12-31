#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/herdr.zsh
# @description Shell integration for Herdr (cached zsh completion).
# @author      ca971
# @license     MIT
# @since       2026-12-22
# @see         https://herdr.dev
# @see         home/dot_config/herdr/config.toml
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_HERDR_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_HERDR_LOADED=1

(( $+commands[herdr] )) || return 0
log_debug "Configuring herdr"

# Register a lazy completion stub: the cached completion (and its compdef)
# is sourced on the first Tab instead of on every shell startup.
function _dotfiles_herdr_completion_load() {
  local _herdr_bin="${commands[herdr]}"
  _dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/herdr-completion.zsh" \
    "$_herdr_bin" "$_herdr_bin" completion zsh
}

function _herdr() {
  _dotfiles_herdr_completion_load || return 1
  _herdr "$@"
}

if (( $+functions[compdef] )); then
  compdef _herdr herdr
fi

log_debug "herdr completion configured (lazy)"

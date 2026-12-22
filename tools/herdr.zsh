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

has "herdr" || return 0
log_debug "Configuring herdr"

local _herdr_bin
_herdr_bin="$(command -v herdr 2>/dev/null)"
_dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/herdr-completion.zsh" \
  "$_herdr_bin" "$_herdr_bin" completion zsh || true
unset _herdr_bin

log_debug "herdr completion configured"

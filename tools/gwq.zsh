#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/gwq.zsh
# @description Zsh completion and shell integration for gwq.
# @author      ca971
# @license     MIT
# @since       2026-12-22
# @see         https://github.com/d-kuro/gwq
# @see         home/dot_config/gwq/config.toml
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_GWQ_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_GWQ_LOADED=1

has "gwq" || return 0
log_debug "Configuring gwq"

local _gwq_bin _gwq_cache _gwq_config
_gwq_bin="$(command -v gwq 2>/dev/null)"
_gwq_cache="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/gwq-completion.zsh"
_gwq_config="$HOME/.config/gwq/config.toml"

# gwq only emits the `gwq cd`/`gwq add` shell wrapper when launch_shell is
# false. Regenerate the cached completion when the config changes.
if [[ -r "$_gwq_config" && "$_gwq_config" -nt "$_gwq_cache" ]]; then
  command rm -f -- "$_gwq_cache" "${_gwq_cache}.stamp"
fi

_dotfiles_cached_init "$_gwq_cache" "$_gwq_bin" "$_gwq_bin" completion zsh || true
unset _gwq_bin _gwq_cache _gwq_config

log_debug "gwq completion and shell integration configured"

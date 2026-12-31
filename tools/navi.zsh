#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/navi.zsh
# @description Zsh integration for navi.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_NAVI_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_NAVI_LOADED=1

(( $+commands[navi] )) || return 0
log_debug "Configuring navi"

# Cache the generated widget instead of forking `navi widget zsh` on every
# shell; _dotfiles_cached_init regenerates it when the binary changes.
local _navi_bin="${commands[navi]}"
_dotfiles_cached_init "${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/navi-widget.zsh" \
  "$_navi_bin" "$_navi_bin" widget zsh || true
unset _navi_bin

function cheat-browse() { navi --tag-rules=all; }
function cheat-add()    { local repo="${1:-}"; [[ -z "$repo" ]] && navi repo browse || navi repo add "$repo"; }
function cheat-edit()   { local dir="${XDG_CONFIG_HOME:-${HOME}/.config}/navi/cheats"; mkdir -p "$dir"; "${EDITOR:-nvim}" "$dir"; }

log_debug "navi configured"

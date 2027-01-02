#!/usr/bin/env zsh
# shellcheck disable=SC1071
# ═══════════════════════════════════════════════════════════════════════════
# @file        tools/carapace.zsh
# @description Zsh integration for carapace.
# @author      ca971
# @license     MIT
# @since       2026-12-18
# @see         home/dot_config/zsh/dot_zshrc
# ═══════════════════════════════════════════════════════════════════════════

[[ -n "${_ZSH_TOOLS_CARAPACE_LOADED:-}" ]] && return 0
readonly _ZSH_TOOLS_CARAPACE_LOADED=1

(( $+commands[carapace] )) || return 0
log_debug "Configuring carapace"


export CARAPACE_CACHE="${XDG_CACHE_HOME:-${HOME}/.cache}/carapace"
local _bridges="zsh"; (( $+commands[fish] )) && _bridges+=",fish"; (( $+commands[bash] )) && _bridges+=",bash"
export CARAPACE_BRIDGES="$_bridges"

local _carapace_bin _carapace_cache
_carapace_bin="${commands[carapace]}"
_carapace_cache="${ZSH_CACHE_DIR:-${XDG_CACHE_HOME}/zsh}/carapace-init-${CARAPACE_BRIDGES//,/-}.zsh"
if (( $+functions[zinit] )) && [[ -o interactive ]]; then
  # Registering ~1000 commands with compdef costs several milliseconds. The
  # first turbo-loaded plugin in plugins-extra sources this cache after the
  # first prompt; non-interactive shells still load it synchronously.
  typeset -g _DOTFILES_CARAPACE_CACHE="$_carapace_cache"
  typeset -g _DOTFILES_CARAPACE_BIN="$_carapace_bin"
else
  _dotfiles_cached_init "$_carapace_cache" "$_carapace_bin" carapace _carapace zsh || true
fi
unset _carapace_bin _carapace_cache

function carapace-list()  { (( $+commands[fzf] )) && carapace --list | fzf --header='Completions' || carapace --list; }
function carapace-info()  { printf "\n  🐢 Carapace\n  ─────────────────\n  Completers: %s\n  Bridges: %s\n  ─────────────────\n\n" "$(carapace --list 2>/dev/null | wc -l | tr -d ' ')" "$CARAPACE_BRIDGES"; }
function carapace-clear() { [[ -d "$CARAPACE_CACHE" ]] && rm -rf "${CARAPACE_CACHE:?}"/* && log_info "Cache cleared"; }

log_debug "carapace configured"
